"""Verification tests for the generated macOS Terminal.app profile."""

import json
import plistlib
import subprocess
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
PALETTE_PATH = REPO_ROOT / "palette" / "one-monokai.json"
TERMINAL_PATH = REPO_ROOT / "terminal" / "OneMonokai.terminal"

EXPECTED_COLOR_KEYS = {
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
}


def resolve_uid(objects: list, value):
    """Resolve an NSKeyedArchiver plistlib.UID reference into $objects."""
    if isinstance(value, plistlib.UID):
        return objects[value.data]
    return value


def parse_hex_rgb(hex_str: str) -> tuple[int, int, int]:
    """Convert a #RRGGBB hex string to integer (R, G, B) components."""
    raw = hex_str.lstrip("#")
    if len(raw) != 6:
        raise ValueError(f"Expected #RRGGBB, got {hex_str!r}")
    return int(raw[0:2], 16), int(raw[2:4], 16), int(raw[4:6], 16)


def decode_archived_srgb_color(blob: bytes) -> tuple[list[float], dict]:
    """Decode an NSKeyedArchiver NSColor blob and return (components, color_space_obj)."""
    archive = plistlib.loads(blob)
    if archive.get("$archiver") != "NSKeyedArchiver":
        raise AssertionError(f"Unexpected archiver: {archive.get('$archiver')!r}")

    objects = archive["$objects"]
    root_obj = resolve_uid(objects, archive["$top"]["root"])
    root_class = resolve_uid(objects, root_obj["$class"])
    if root_class.get("$classname") != "NSColor":
        raise AssertionError(f"Expected NSColor class, got {root_class.get('$classname')!r}")

    color_space = resolve_uid(objects, root_obj["NSCustomColorSpace"])
    cs_class = resolve_uid(objects, color_space["$class"])
    if cs_class.get("$classname") != "NSColorSpace":
        raise AssertionError(f"Expected NSColorSpace class, got {cs_class.get('$classname')!r}")

    icc_bytes = resolve_uid(objects, color_space["NSICC"])
    components_raw = root_obj["NSComponents"].decode("ascii").strip("\x00 ")
    components = [float(part) for part in components_raw.split()]
    return components, {"NSID": color_space.get("NSID"), "NSICC": icc_bytes}


class TerminalPlistTests(unittest.TestCase):
    """Verify OneMonokai.terminal matches palette/one-monokai.json and macOS expectations."""

    @classmethod
    def setUpClass(cls) -> None:
        with PALETTE_PATH.open("r", encoding="utf-8") as handle:
            cls.palette = json.load(handle)
        with TERMINAL_PATH.open("rb") as handle:
            cls.profile = plistlib.load(handle)

    def test_plutil_lint(self) -> None:
        result = subprocess.run(
            ["plutil", "-lint", str(TERMINAL_PATH)],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, msg=result.stderr or result.stdout)

    def test_profile_metadata_and_no_font_key(self) -> None:
        self.assertEqual(self.profile.get("name"), "One Monokai")
        self.assertEqual(self.profile.get("type"), "Window Settings")
        self.assertEqual(self.profile.get("TerminalType"), "xterm-256color")
        self.assertIs(self.profile.get("FontAntialias"), True)
        self.assertIs(self.profile.get("UseBrightBold"), False)
        self.assertIs(self.profile.get("DynamicANSIForegroundColors"), False)
        self.assertEqual(self.profile.get("columnCount"), 110)
        self.assertEqual(self.profile.get("rowCount"), 32)
        self.assertEqual(self.profile.get("shellExitAction"), 1)
        self.assertEqual(self.profile.get("ProfileCurrentVersion"), 2.07)
        self.assertNotIn("Font", self.profile)
        self.assertNotIn("CursorTextColor", self.profile)

    def test_all_21_colors_srgb_round_trip(self) -> None:
        palette_colors = self.palette["colors"]
        self.assertEqual(set(palette_colors.keys()), EXPECTED_COLOR_KEYS)
        for key in EXPECTED_COLOR_KEYS:
            self.assertIn(key, self.profile, f"Missing color key {key} in .terminal profile")
            raw_blob = self.profile[key]
            self.assertIsInstance(raw_blob, bytes, f"{key} must be serialized bytes")

            components, color_space = decode_archived_srgb_color(raw_blob)
            self.assertEqual(color_space["NSID"], 7, f"{key} must use sRGB NSID=7")
            self.assertIn(b"sRGB", color_space["NSICC"], f"{key} ICC profile must be sRGB")
            self.assertEqual(len(components), 4, f"{key} must have 4 RGBA components")

            r_int, g_int, b_int = parse_hex_rgb(palette_colors[key])
            expected = (r_int / 255.0, g_int / 255.0, b_int / 255.0, 1.0)
            for idx, (actual_val, expected_val) in enumerate(zip(components, expected)):
                self.assertAlmostEqual(
                    actual_val,
                    expected_val,
                    delta=1e-4,
                    msg=f"{key} component[{idx}] mismatch: {actual_val} vs {expected_val}",
                )

    def test_finalized_color_overrides(self) -> None:
        expected_overrides = {
            "ANSIBlueColor": (97, 175, 239),        # #61afef
            "ANSIBrightBlueColor": (97, 175, 239),  # #61afef
            "ANSIBrightMagentaColor": (198, 120, 221),  # #c678dd
        }
        for key, rgb in expected_overrides.items():
            components, _ = decode_archived_srgb_color(self.profile[key])
            for idx, channel in enumerate(rgb):
                self.assertAlmostEqual(
                    components[idx],
                    channel / 255.0,
                    delta=1e-4,
                    msg=f"{key} channel {idx} did not match finalized override",
                )


if __name__ == "__main__":
    unittest.main()
