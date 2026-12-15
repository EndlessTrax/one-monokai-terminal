#!/usr/bin/env swift

import AppKit
import Foundation

struct PaletteFile: Decodable {
    let name: String
    let id: String
    let repository: String
    let version: String
    let colors: [String: String]
}

struct BuildOptions {
    var palettePath = "palette/one-monokai.json"
    var outputPath = "terminal/OneMonokai.terminal"
}

enum BuildError: Error, CustomStringConvertible {
    case invalidArguments(String)
    case missingColorKeys([String])
    case invalidHexColor(key: String, value: String)
    case archivingFailed(key: String)

    var description: String {
        switch self {
        case let .invalidArguments(message):
            return message
        case let .missingColorKeys(keys):
            return "Missing required color keys in palette JSON: \(keys.joined(separator: ", "))"
        case let .invalidHexColor(key, value):
            return "Invalid hex color '\(value)' for key '\(key)'; expected #RRGGBB"
        case let .archivingFailed(key):
            return "Failed to archive NSColor for key '\(key)'"
        }
    }
}

let requiredColorKeys: [String] = [
    "BackgroundColor",
    "TextColor",
    "TextBoldColor",
    "CursorColor",
    "SelectionColor",
    "ANSIBlackColor",
    "ANSIRedColor",
    "ANSIGreenColor",
    "ANSIYellowColor",
    "ANSIBlueColor",
    "ANSIMagentaColor",
    "ANSICyanColor",
    "ANSIWhiteColor",
    "ANSIBrightBlackColor",
    "ANSIBrightRedColor",
    "ANSIBrightGreenColor",
    "ANSIBrightYellowColor",
    "ANSIBrightBlueColor",
    "ANSIBrightMagentaColor",
    "ANSIBrightCyanColor",
    "ANSIBrightWhiteColor",
]

func printUsage() {
    let usage = """
    Usage: build-terminal.swift [OPTIONS]

    Generate a macOS Terminal.app .terminal profile from a canonical JSON palette.

    Options:
      --palette <path>   Path to palette JSON (default: palette/one-monokai.json)
      --output <path>    Path to output .terminal plist (default: terminal/OneMonokai.terminal)
      -h, --help         Show this help message and exit
    """
    print(usage)
}

func parseArguments(_ args: [String]) throws -> BuildOptions? {
    var options = BuildOptions()
    var index = 1

    while index < args.count {
        let arg = args[index]
        switch arg {
        case "-h", "--help":
            printUsage()
            return nil
        case "--palette":
            guard index + 1 < args.count else {
                throw BuildError.invalidArguments("Missing value for --palette")
            }
            options.palettePath = args[index + 1]
            index += 2
        case "--output":
            guard index + 1 < args.count else {
                throw BuildError.invalidArguments("Missing value for --output")
            }
            options.outputPath = args[index + 1]
            index += 2
        default:
            throw BuildError.invalidArguments("Unknown option: \(arg)")
        }
    }

    return options
}

/// Parses a `#RRGGBB` hex string into an explicit sRGB `NSColor` so Terminal.app
/// preserves exact hex rendering without Display P3 or legacy gamma shifts.
func srgbColor(from hex: String, key: String) throws -> NSColor {
    let trimmed = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.hasPrefix("#") else {
        throw BuildError.invalidHexColor(key: key, value: hex)
    }
    let hexDigits = String(trimmed.dropFirst())
    guard hexDigits.count == 6,
          hexDigits.allSatisfy({ $0.isHexDigit }),
          let rgbValue = UInt32(hexDigits, radix: 16) else {
        throw BuildError.invalidHexColor(key: key, value: hex)
    }

    let red = CGFloat((rgbValue >> 16) & 0xFF) / 255.0
    let green = CGFloat((rgbValue >> 8) & 0xFF) / 255.0
    let blue = CGFloat(rgbValue & 0xFF) / 255.0

    return NSColor(srgbRed: red, green: green, blue: blue, alpha: 1.0)
}

func archiveColor(_ color: NSColor, key: String) throws -> Data {
    // Terminal.app expects NSKeyedArchiver blobs matching macOS Window Settings plists.
    return try NSKeyedArchiver.archivedData(withRootObject: color, requiringSecureCoding: false)
}

func buildTerminalProfile(from palette: PaletteFile) throws -> [String: Any] {
    let missingKeys = requiredColorKeys.filter { palette.colors[$0] == nil }
    guard missingKeys.isEmpty else {
        throw BuildError.missingColorKeys(missingKeys)
    }

    var profile: [String: Any] = [
        "name": palette.name,
        "type": "Window Settings",
        "ProfileCurrentVersion": 2.07,
        "TerminalType": "xterm-256color",
        "FontAntialias": true,
        "UseBrightBold": false,
        "DynamicANSIForegroundColors": false,
        "columnCount": 110,
        "rowCount": 32,
        "shellExitAction": 1,
    ]

    for key in requiredColorKeys {
        guard let hex = palette.colors[key] else {
            throw BuildError.missingColorKeys([key])
        }
        let color = try srgbColor(from: hex, key: key)
        profile[key] = try archiveColor(color, key: key)
    }

    return profile
}

func run() throws {
    guard let options = try parseArguments(CommandLine.arguments) else {
        return
    }

    let paletteURL = URL(fileURLWithPath: options.palettePath)
    let outputURL = URL(fileURLWithPath: options.outputPath)

    let jsonData = try Data(contentsOf: paletteURL)
    let palette = try JSONDecoder().decode(PaletteFile.self, from: jsonData)
    let profile = try buildTerminalProfile(from: palette)

    let plistData = try PropertyListSerialization.data(
        fromPropertyList: profile,
        format: .xml,
        options: 0
    )

    let outputDir = outputURL.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
    try plistData.write(to: outputURL, options: .atomic)

    print("Generated \(options.outputPath) (\(requiredColorKeys.count) sRGB color keys) from \(options.palettePath)")
}

do {
    try run()
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
