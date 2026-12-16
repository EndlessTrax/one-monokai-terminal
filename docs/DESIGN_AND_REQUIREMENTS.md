# One Monokai for macOS Terminal.app & Zsh — Design and Requirements Document

**Document Status:** Implemented  
**Repository Name:** `one-monokai-terminal`  
**Terminal.app Profile Name:** `One Monokai` (`terminal/OneMonokai.terminal`)  
**Zsh Theme Identifier:** `one-monokai`  
**Target Platform:** Stock macOS `Terminal.app` + Apple-shipped `zsh` (5.9+, macOS 14+)  
**Upstream Color Reference:** [`azemoh/vscode-one-monokai`](https://github.com/azemoh/vscode-one-monokai) (`themes/OneMonokai-color-theme.json`, MIT License)  
**Distribution Target:** Public GitHub Repository (`EndlessTrax/one-monokai-terminal`, MIT License) & Homebrew Tap (`EndlessTrax/homebrew-tap`)

---

## 1. Document Metadata & Overview

### 1.1 Vision & Purpose

This project brings the **One Monokai** aesthetic—Joshua Azemoh's popular blend of Atom One Dark's cool charcoal background and Monokai's vivid, balanced syntax accents—to the **out-of-the-box macOS terminal stack**: `Terminal.app` paired with `zsh`.

Most terminal themes target third-party GPU emulators (iTerm2, Alacritty, Kitty, Ghostty) or require patched Nerd Fonts and heavy plugin frameworks. This project is explicitly engineered so a stock macOS installation achieves cohesive, high-fidelity One Monokai styling with **zero third-party runtime dependencies**, while still conforming to Zsh community standards so users of Oh My Zsh or modern Zsh plugin managers can adopt it effortlessly.

### 1.2 Target Environment

- **Terminal Emulator:** Apple `Terminal.app` (stock macOS, `xterm-256color`, 16-color ANSI palette + 256-color indexed support; no 24-bit TrueColor escape sequence support).
- **Shell:** Apple-shipped `zsh` (`5.9` on current macOS; minimum supported `zsh 5.8+`).
- **Fonts:** Stock macOS monospace fonts (`SF Mono` or `Menlo`), requiring no Powerline or Nerd Font glyphs by default.
- **Build-Time Tooling (maintainers only):** Stock macOS `/usr/bin/swift` (AppKit/Foundation), `/usr/bin/plutil`, `/usr/bin/python3` (for verification tests). End users can install the pre-built `.terminal` profile directly.

### 1.3 Scope & Deliverables

The project consists of **two modular, independently usable components**:

1. **Terminal.app Color Profile (`terminal/OneMonokai.terminal`)**
   - Native macOS XML property list containing sRGB `NSColor` blobs serialized via `NSKeyedArchiver`, matching the One Monokai palette.
   - Reproducibly generated from a single canonical JSON palette file (`palette/one-monokai.json`).
2. **Zsh Prompt & Shell Styling Theme (`one-monokai`)**
   - ANSI-16-first native Zsh prompt (`prompt_one-monokai_setup`) with built-in Git status (`vcs_info`), execution duration, SSH/root awareness, and exit-code feedback.
   - BSD `LSCOLORS` / GNU `LS_COLORS` / Zsh completion list-color alignment.
   - Opt-in styling presets for `zsh-syntax-highlighting` and `zsh-autosuggestions`.
   - Homebrew (`EndlessTrax/homebrew-tap`) and manual `git clone` distribution, preserved entrypoints for Zsh `promptinit`, Oh My Zsh, Zsh Plugin Standard managers, and direct sourcing, plus the `preview.zsh` utility.

### 1.4 Non-Goals (v1)

- **No ports to other terminal emulators in v1** (iTerm2, Alacritty, Kitty, Ghostty, WezTerm). The canonical `palette/one-monokai.json` is structured so future exporters can target them cleanly.
- **No mandatory Nerd Font / Powerline icon dependencies** (only standard Unicode/ASCII glyphs that render cleanly in SF Mono and Menlo).
- **No binary prompt engines or external runtimes** (no Rust/Go binaries, Python prompts, or Node.js dependencies).
- **No SIP-violating `Terminal.app` injections or private framework hacks.**
- **No `Font` key override in v1:** `OneMonokai.terminal` intentionally omits the `Font` key so importing the profile preserves each user's existing `Terminal.app` font and size (optional font presets are tracked as a future enhancement).

---

## 2. Color System & Palette Specification (Single Source of Truth)

All color definitions live in a single canonical file: `palette/one-monokai.json`. Every build artifact and shell styling constant derives from this palette.

### 2.1 Canonical Palette Mapping (`azemoh/vscode-one-monokai`)

Hex values below are taken from `themes/OneMonokai-color-theme.json` in `azemoh/vscode-one-monokai`.

#### Base UI Colors

| Terminal.app Plist Key | Upstream VS Code Key | Hex | RGB (0–255) | Role |
| :--- | :--- | :--- | :--- | :--- |
| `BackgroundColor` | `editor.background` | `#282c34` | `40, 44, 52` | Primary terminal canvas |
| `TextColor` | `terminal.foreground` | `#abb2bf` | `171, 178, 191` | Default foreground text |
| `TextBoldColor` | `terminal.ansiWhite` *(derived)* | `#d7dae0` | `215, 218, 224` | Bold text foreground |
| `CursorColor` | `editorCursor.foreground` | `#f8f8f0` | `248, 248, 240` | Caret / block cursor fill *(Terminal.app computes contrasting cursor text automatically)* |
| `SelectionColor` | `editor.selectionBackground` | `#3e4451` | `62, 68, 81` | Highlighted text background |

#### Standard ANSI Colors (0–7)

| Slot | Terminal.app Plist Key | Upstream VS Code Key | Hex | RGB (0–255) | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `0` | `ANSIBlackColor` | `terminal.ansiBlack` | `#2d3139` | `45, 49, 57` | Subtle dark surface |
| `1` | `ANSIRedColor` | `terminal.ansiRed` | `#e06c75` | `224, 108, 117` | Coral red (errors, keywords) |
| `2` | `ANSIGreenColor` | `terminal.ansiGreen` | `#98c379` | `152, 195, 121` | Sage green (success, functions) |
| `3` | `ANSIYellowColor` | `terminal.ansiYellow` | `#e5c07b` | `229, 192, 123` | Warm yellow (strings, warnings) |
| `4` | `ANSIBlueColor` | `terminal.ansiBlue` *(adapted)* | `#61afef` | `97, 175, 239` | One Monokai signature editor blue (~6.2:1 contrast; upstream `terminal.ansiBlue` is `#528bff`) |
| `5` | `ANSIMagentaColor` | `terminal.ansiMagenta` | `#c678dd` | `198, 120, 221` | Orchid purple (branches, constants) |
| `6` | `ANSICyanColor` | `terminal.ansiCyan` | `#56b6c2` | `86, 182, 194` | Cool cyan (paths, operators) |
| `7` | `ANSIWhiteColor` | `terminal.ansiWhite` | `#d7dae0` | `215, 218, 224` | Light gray-white |

#### Bright ANSI Colors (8–15)

| Slot | Terminal.app Plist Key | Upstream VS Code Key | Hex | RGB (0–255) | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `8` | `ANSIBrightBlackColor` | `terminal.ansiBrightBlack` | `#7f848e` | `127, 132, 142` | Muted slate (comments, duration, autosuggestions) |
| `9` | `ANSIBrightRedColor` | `terminal.ansiBrightRed` | `#f44747` | `244, 71, 71` | Vivid error red |
| `10` | `ANSIBrightGreenColor` | `terminal.ansiBrightGreen` | `#98c379` | `152, 195, 121` | Same as ANSI Green upstream |
| `11` | `ANSIBrightYellowColor` | `terminal.ansiBrightYellow` | `#e5c07b` | `229, 192, 123` | Same as ANSI Yellow upstream |
| `12` | `ANSIBrightBlueColor` | `terminal.ansiBrightBlue` *(adapted)* | `#61afef` | `97, 175, 239` | Matches `ANSIBlueColor` (`#61afef`) for consistency; upstream `terminal.ansiBrightBlue` is `#528bff` |
| `13` | `ANSIBrightMagentaColor` | `terminal.ansiBrightMagenta` *(adapted)* | `#c678dd` | `198, 120, 221` | Replaces upstream `#7e0097` (~1.7:1 contrast) for WCAG AA readability; see Section 2.3 |
| `14` | `ANSIBrightCyanColor` | `terminal.ansiBrightCyan` | `#56b6c2` | `86, 182, 194` | Same as ANSI Cyan upstream |
| `15` | `ANSIBrightWhiteColor` | `terminal.ansiBrightWhite` | `#d7dae0` | `215, 218, 224` | Same as ANSI White upstream |

#### Upstream Syntax Accent Reference (`tokenColors`)

For semantic parity in Zsh prompt segments and `zsh-syntax-highlighting` presets, the following syntax accents from `OneMonokai-color-theme.json` serve as the design reference:

| Syntax Role | Upstream Hex | Nearest ANSI-16 Slot |
| :--- | :--- | :--- |
| Keywords, storage, logical operators | `#e06c75` | `1` (`red`) |
| Functions, built-ins, inherited classes | `#98c379` | `2` (`green`) |
| Classes, modules, types, object variables | `#61afef` | `4` (`blue`, `#61afef`) |
| Function parameters (italic upstream) | `#d19a66` | `3` (`yellow`, `#e5c07b`) |
| Strings | `#e5c07b` | `3` (`yellow`) |
| Constants, numbers, booleans | `#c678dd` | `5` (`magenta`) |
| Operators / punctuation / escape chars | `#56b6c2` | `6` (`cyan`) |
| Comments / muted metadata | `#676f7d` / `#7f848e` | `8` (`bright black`) |

### 2.2 macOS `Terminal.app` Technical Constraints

1. **Why ANSI-16 is Mandatory (`%F{color}` / `%F{0..15}` instead of TrueColor `#rrggbb`):**
   - Stock macOS `Terminal.app` advertises `xterm-256color` (16 customizable ANSI slots + fixed 216-color cube + 24 grayscale steps) and **does not support 24-bit TrueColor (`\e[38;2;R;G;Bm`) escape sequences**.
   - When Zsh receives `%F{#e06c75}` on a terminal without `truecolor` capability, Zsh downsamples the RGB triple into the nearest fixed xterm-256 palette entry—producing inaccurate, washed-out hues instead of One Monokai's exact colors.
   - By exclusively using the 16 ANSI color slots (`%F{red}`, `%F{green}`, `%F{blue}`, `%F{8}`, etc.), `Terminal.app` looks up the exact sRGB `NSColor` objects stored inside `OneMonokai.terminal`. Every prompt element and CLI output renders pixel-for-pixel at the exact One Monokai hex values.

2. **sRGB Color Space Accuracy (`NSKeyedArchiver`):**
   - `Terminal.app` stores each of the 21 color keys as a base64-encoded binary property list serialized by `NSKeyedArchiver` wrapping an `NSColor` instance.
   - Legacy macOS profiles sometimes archive `NSColor` in device/generic RGB (gamma ~1.8), causing noticeable color shift and washed-out contrast on modern wide-gamut Display P3 Mac screens.
   - The profile generator (`scripts/build-terminal.swift`) must instantiate colors using `NSColor(srgbRed:green:blue:alpha:)` so the archived object explicitly carries the **sRGB** color space tag (`NSColorSpace = 6` / `NSCustomColorSpace = sRGB`).

### 2.3 Accessibility & WCAG Contrast Analysis

Relative luminance and contrast ratios against the primary background `#282c34` (luminance ~`0.025`):

| Color | Hex | Approx. Contrast vs `#282c34` | WCAG AA Normal Text (`>= 4.5:1`) | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Text (`TextColor`) | `#abb2bf` | ~7.4 : 1 | Pass | Primary readable foreground |
| White / Bold (`ANSIWhiteColor`) | `#d7dae0` | ~10.6 : 1 | Pass | High emphasis text |
| Cursor (`CursorColor`) | `#f8f8f0` | ~13.6 : 1 | Pass | Cursor text uses `#282c34` |
| Red (`ANSIRedColor`) | `#e06c75` | ~4.9 : 1 | Pass | Error glyph, keywords |
| Bright Red (`ANSIBrightRedColor`) | `#f44747` | ~4.4 : 1 | Near-AA (Large/Bold pass) | Matches upstream |
| Green (`ANSIGreenColor`) | `#98c379` | ~7.9 : 1 | Pass | Success glyph, functions |
| Yellow (`ANSIYellowColor`) | `#e5c07b` | ~9.1 : 1 | Pass | Warnings, env badge |
| Blue (`ANSIBlueColor`) | `#61afef` | ~6.2 : 1 | Pass | Directories, classes (adapted from `#528bff` for legibility & editor parity) |
| Magenta (`ANSIMagentaColor`) | `#c678dd` | ~5.0 : 1 | Pass | Git branch, constants |
| Cyan (`ANSICyanColor`) | `#56b6c2` | ~6.9 : 1 | Pass | Paths, SSH/host info |
| Bright Black (`ANSIBrightBlackColor`) | `#7f848e` | ~4.0 : 1 | AA Large / UI metadata | Dimmed duration & suggestions |
| **Upstream Bright Magenta** | **`#7e0097`** | **~1.7 : 1** | **FAIL** | Virtually illegible on `#282c34` *(replaced by `#c678dd`)* |

**Design Decision on Bright Magenta:** Upstream `vscode-one-monokai` sets `terminal.ansiBrightMagenta` to `#7e0097`, which yields ~1.7:1 contrast against `#282c34` and makes tools that emit bold/bright magenta (such as `git diff`, `npm`, `pytest`, and `ls`) nearly unreadable.

- **v1 Behavior:** Maps `ANSIBrightMagentaColor` to `#c678dd` (~5.0:1 contrast), matching `ANSIMagentaColor` just as upstream already unifies Green/Yellow/Blue/Cyan/White across normal and bright slots.

---

## 3. Functional Requirements

| ID | Requirement | Details & Acceptance Criteria |
| :--- | :--- | :--- |
| **FR-1** | **Reproducible `.terminal` Profile Generation** | `scripts/build-terminal.swift` reads `palette/one-monokai.json` and emits `terminal/OneMonokai.terminal` as an XML plist with `NSKeyedArchiver`-encoded sRGB `NSColor` blobs. Zero external dependencies beyond macOS system Swift (`Foundation`, `AppKit`). Supports `--palette <path>` and `--output <path>`. |
| **FR-2** | **Complete `Terminal.app` Profile Settings** | Generated profile includes all 21 color keys, `name = "One Monokai"`, `type = "Window Settings"`, `ProfileCurrentVersion = 2.07`, `TerminalType = "xterm-256color"`, `FontAntialias = true`, `UseBrightBold = false`, `DynamicANSIForegroundColors = false`, `columnCount = 110`, `rowCount = 32`, and `shellExitAction = 1`. The `Font` key is intentionally **omitted** in v1 so importing the profile preserves the user's existing `Terminal.app` font and size (future enhancement). |
| **FR-3** | **Native Zsh Prompt Theme (`one-monokai`)** | Built using Zsh 5.8+ builtins (`autoload -Uz vcs_info add-zsh-hook zsh/datetime`). Displays:<br>• **SSH / Root Context:** `user@host` in Cyan (`%F{6}`), shown only when `$SSH_CONNECTION` is non-empty or `EUID == 0`.<br>• **Smart Directory Path:** Truncated working directory `%(4~\|…/%3~\|%~)` in Blue (`%F{4}`).<br>• **Git Segment (`vcs_info`):** Current branch in Magenta (`%F{5}`), staged (`+` in Green `%F{2}`), unstaged (`*` in Red `%F{1}`), and repository action state (`merge`, `rebase`, etc. in Yellow `%F{3}`).<br>• **Exit-Code Prompt Glyph:** `❯` (automatic ASCII fallback `>` on non-UTF-8 locales / `TERM=dumb`, or via `zstyle`), Green (`%F{2}`) on exit code `0`, Red (`%F{1}`) on non-zero.<br>• **Right Prompt (`RPROMPT`, optional):** Execution duration when `>= threshold` (default `3s`) in Bright Black (`%F{8}`), plus optional active Python/Node/venv indicator in Yellow (`%F{3}`). |
| **FR-4** | **Shell Ecosystem Color Harmony** | • Enables `CLICOLOR=1` and exports a 22-char BSD `LSCOLORS` tailored to macOS `/bin/ls` using the One Monokai ANSI-16 slots.<br>• Exports matching GNU `LS_COLORS` (if `gls`/GNU tools are used) and configures `zstyle ':completion:*' list-colors` so Zsh tab-completion matches `ls`.<br>• Provides opt-in `zsh/extras/syntax-highlighting.zsh` configuring `ZSH_HIGHLIGHT_STYLES` and `ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=8"` aligned with One Monokai `tokenColors`. |
| **FR-5** | **Graceful Degradation & Accessibility** | Honors [`NO_COLOR`](https://no-color.org/) (when non-empty, disables all color escapes), `TERM=dumb` (minimal plain prompt without ANSI codes or hooks), terminals reporting `< 8` colors (`$terminfo[colors]`), and non-UTF-8 locales (automatically falling back from `❯` / `…` to ASCII `>` / `...`). |
| **FR-6** | **Native `zstyle` Configuration API** | All user customization is configured declaratively via `zstyle ':prompt:one-monokai:*' <key> <value>` (e.g., `symbol`, `ascii-only`, `git-dirty`, `cmd-duration-threshold`, `dir-truncate-depth`, `show-rprompt`, `show-venv`), avoiding fragile global env-var pollution. |
| **FR-7** | **Simple Installation & Homebrew Distribution** | Primary installation via:<br>1. Homebrew (`brew install EndlessTrax/tap/one-monokai-terminal`), installing assets to `pkgshare`, symlinking `prompt_one-monokai_setup` into `zsh/site-functions`, and printing minimal `caveats` setup commands.<br>2. Manual `git clone` (plus standalone `OneMonokai.terminal` asset on GitHub Releases).<br>Preserves thin entrypoints for direct `source` / Oh My Zsh (`one-monokai.zsh-theme`), Zsh Plugin Standard managers (`one-monokai.plugin.zsh`), and native Zsh `promptinit` (`zsh/functions/prompt_one-monokai_setup`). Never edits `~/.zshrc` or `Terminal.app` defaults automatically. |
| **FR-8** | **Visual Preview & Diagnostics** | `scripts/preview.zsh` prints 16 ANSI color swatches with expected hex codes, sample One Monokai prompt states, `LSCOLORS` samples, and environment diagnostics (`TERM`, `ZDOTDIR`, `zsh --version`, `NO_COLOR`). |

---

## 4. Non-Functional Requirements & Zsh Community Best Practices

### 4.1 Performance Targets

- **Theme Load Time:** `< 10 ms` total overhead on shell startup.
- **Prompt Render Latency:** `< 20 ms` in clean/small-to-medium Git repositories.
- **Lazy Loading:** All Zsh builtins (`vcs_info`, `add-zsh-hook`, `zsh/datetime`) are loaded via `autoload -Uz` or `zmodload` only when initializing the theme.
- **Large Repository Escape Hatch:** Users can disable `check-for-changes` via `zstyle ':prompt:one-monokai:*' git-dirty false` to avoid synchronous `git status` overhead on massive monorepos. *(Async `vcs_info` worker support is scoped as a clean v2 enhancement.)*

### 4.2 Zsh Coding & Hygiene Standards

1. **Hook Registration via `add-zsh-hook`:**
   - Never define bare `precmd()` or `preexec()` functions, which silently overwrite user or plugin hooks.
   - Always register `prompt_one-monokai_precmd` and `prompt_one-monokai_preexec` using `autoload -Uz add-zsh-hook`.
2. **Avoid `setopt PROMPT_SUBST` (Use `psvar` Instead):**
   - Prefer Zsh's native `psvar` array (`%1v`, `%2v`, `%3v`, ...) in `PROMPT` / `RPROMPT` rather than enabling `PROMPT_SUBST`.
   - Using `psvar` prevents arbitrary command/parameter expansion vulnerabilities when `cd`-ing into directories or checking out Git branches containing `$()`, backticks, or `%` characters. Literal `%` characters inside dynamic segments are safe inside `%Nv` escapes.
3. **Option Isolation (`emulate -L zsh`):**
   - Every internal helper function begins with `emulate -L zsh` (or `setopt local_options`) so user options (`SH_WORD_SPLIT`, `KSH_ARRAYS`, `NO_UNSET`, etc.) cannot break theme logic, and theme options never leak into the interactive shell.
4. **Strict Namespace Hygiene & `promptinit` Cleanup:**
   - Prefix all internal functions and globals with `_one_monokai_` (or `__one_monokai_`).
   - Declare all temporary variables `local` inside functions.
   - Implement `prompt_one-monokai_cleanup` per `promptinit` conventions to deregister hooks (`add-zsh-hook -d`) and unset theme state (`PROMPT`, `RPROMPT`, `psvar` slots, `_one_monokai_*` vars/functions) when switching themes.
5. **Zsh Plugin Standard `$ZERO` Handling:**
   - Entrypoints (`one-monokai.plugin.zsh`, `one-monokai.zsh-theme`) resolve their directory using the [Zsh Plugin Standard](https://zdharma-continuum.github.io/Zsh-100-Commits-Club/Zsh-Plugin-Standard.html) idiom:

     ```zsh
     0="${ZERO:-${${0:#$ZSH_ARGZERO}:-${(%):-%N}}}"
     0="${${(M)0:#/*}:-$PWD/$0}"
     ```

     This guarantees symlink-safe, plugin-manager-safe path resolution without spawning external `dirname`/`readlink` processes.
6. **Pure Zsh & Safe Builtins:**
   - Zero subprocesses (`sed`, `awk`, `tr`, `tput`) inside prompt hooks. Use Zsh parameter expansion flags, `zsh/datetime` (`$EPOCHREALTIME`), and `print -r --` instead of `echo`.

### 4.3 Public GitHub & Open-Source Standards

- **License:** MIT License in `LICENSE`, explicitly crediting Joshua Azemoh (`azemoh/vscode-one-monokai`), Atom One Dark, and Monokai.
- **Documentation:**
  - `README.md` with Terminal.app screenshots, palette table, simplified Homebrew + `git clone` installation instructions (with collapsed alternative-loader details for native `promptinit`, Oh My Zsh, and plugin managers), and `zstyle` reference.
  - `CONTRIBUTING.md` and `.editorconfig` (release notes are published via GitHub Releases).
- **Release Engineering:** Semantic Versioning (`v1.0.0`, etc.) via `.github/workflows/deploy.yml`, publishing `OneMonokai.terminal`, the release `.tar.gz`, and `SHA256SUMS.txt` on GitHub Releases and opening a pull request to update `Formula/one-monokai-terminal.rb` in `EndlessTrax/homebrew-tap`.

---

## 5. System Architecture & Repository Layout

### 5.1 Architecture Diagram

```mermaid
flowchart LR
    P["palette/one-monokai.json (Single Source of Truth)"] --> B["scripts/build-terminal.swift"]
    B --> T["terminal/OneMonokai.terminal (XML Plist + sRGB NSColor)"]
    T -->|"Imported via open / Terminal Settings"| APP["macOS Terminal.app (ANSI 0-15 Palette)"]
    APP -->|"Renders %F{0..15} exact sRGB"| ZSH["Zsh Prompt & Extras"]
    Z1["zsh/functions/prompt_one-monokai_setup"] --> ZSH
    Z2["zsh/extras/lscolors.zsh"] --> ZSH
    Z3["zsh/extras/syntax-highlighting.zsh (opt-in)"] --> ZSH
    E1["one-monokai.plugin.zsh"] --> Z1
    E2["one-monokai.zsh-theme"] --> Z1
```

### 5.2 Repository Directory Tree

```text
one-monokai-terminal/
├── LICENSE
├── README.md
├── CONTRIBUTING.md
├── .editorconfig
├── .github/
│   └── workflows/
│       ├── ci.yml                       # macos-latest CI: plutil, deterministic build, Python tests, zsh -f suite
│       └── deploy.yml                   # Tag release build, GitHub Release upload, and Homebrew tap PR
├── docs/
│   ├── DESIGN_AND_REQUIREMENTS.md       # This specification
│   └── preview.png                      # Terminal.app & Zsh preview screenshot
├── packaging/
│   └── homebrew/
│       └── one-monokai-terminal.rb      # Reference Homebrew formula template
├── palette/
│   └── one-monokai.json                 # Canonical One Monokai hex palette & metadata
├── terminal/
│   └── OneMonokai.terminal              # Pre-built Terminal.app XML plist (generated from palette JSON)
├── zsh/
│   ├── functions/
│   │   └── prompt_one-monokai_setup     # Core promptinit-compatible theme & cleanup logic
│   └── extras/
│       ├── lscolors.zsh                 # CLICOLOR, BSD LSCOLORS, GNU LS_COLORS, completion list-colors
│       └── syntax-highlighting.zsh      # Opt-in zsh-syntax-highlighting & zsh-autosuggestions presets
├── one-monokai.plugin.zsh               # Zsh Plugin Standard entrypoint (Antidote/Zinit/Sheldon/etc.)
├── one-monokai.zsh-theme                # Oh My Zsh & direct-source entrypoint
├── scripts/
│   ├── build-terminal.swift             # Generates terminal/OneMonokai.terminal from palette/one-monokai.json
│   ├── preview.zsh                      # ANSI-16 swatch, prompt & diagnostic previewer
│   └── render-homebrew-formula.py       # Renders Formula/one-monokai-terminal.rb with SHA-256 & syntax checks
└── tests/
    ├── test_homebrew_formula.py         # Verifies formula rendering, ruby -c, and simulated Homebrew layout
    ├── test_terminal_plist.py           # Verifies all 21 NSKeyedArchiver sRGB NSColors against palette JSON
    └── test_zsh_prompt.zsh              # Clean zsh -f behavioral, hook, cleanup & NO_COLOR tests
```

### 5.3 DRY Entrypoint Delegation

Both `one-monokai.plugin.zsh` and `one-monokai.zsh-theme` share zero duplicated prompt logic:

1. Resolve the repository root via `$ZERO`.
2. Add `<repo>/zsh/functions` to `$fpath` if not already present.
3. Optionally source `zsh/extras/lscolors.zsh` (unless disabled via `zstyle`).
4. Run `autoload -Uz prompt_one-monokai_setup && prompt_one-monokai_setup`.

Users who prefer pure `promptinit` simply add `<repo>/zsh/functions` to `$fpath` and run `autoload -Uz promptinit && promptinit && prompt one-monokai`.

---

## 6. Detailed Component Specifications

### 6.1 Component A: `OneMonokai.terminal` & `build-terminal.swift`

- **Input:** `palette/one-monokai.json`
- **CLI Interface:**

  ```text
  swift scripts/build-terminal.swift [--palette palette/one-monokai.json] [--output terminal/OneMonokai.terminal]
  ```

- **Color Serialization:**
  - Parse `#RRGGBB` into normalized `CGFloat` values (`component / 255.0`).
  - Instantiate `NSColor(srgbRed: r, green: g, blue: b, alpha: 1.0)`.
  - Archive using `NSKeyedArchiver.archivedData(withRootObject: color, requiringSecureCoding: false)` (matching `Terminal.app`'s expected `NSKeyedArchiver` binary plist `<data>` format).
- **Font Handling (v1):**
  - Explicitly **omit** the `Font` key from `OneMonokai.terminal` so importing the profile does not overwrite the user's existing `Terminal.app` font and size (optional font presets are deferred to a future enhancement).
- **Required Profile Keys:**
  - All 21 color keys from Section 2.1.
  - `name`: `"One Monokai"`
  - `type`: `"Window Settings"`
  - `ProfileCurrentVersion`: `2.07` (real)
  - `TerminalType`: `"xterm-256color"`
  - `FontAntialias`: `true`
  - `UseBrightBold`: `false` *(prevents bold text from unexpectedly shifting ANSI colors 0–7 to 8–15, preserving intentional palette distinctions)*
  - `DynamicANSIForegroundColors`: `false` *(prevents macOS from dynamically adjusting ANSI colors at runtime)*
  - `columnCount`: `110`, `rowCount`: `32`
  - `shellExitAction`: `1` (close if shell exited cleanly)
- **Output Format:** Standard XML property list written via `PropertyListSerialization.data(fromPropertyList: ..., format: .xml, options: 0)`, validated with `plutil -lint`.

### 6.2 Component B: `prompt_one-monokai_setup`

#### Visual Layout Mockups

1. **Normal Directory:**

   ```text
   ~/code/one-monokai-terminal ❯
   ```

   *(Blue path, Green `❯`)*

2. **Git Repository (Clean):**

   ```text
   ~/code/one-monokai-terminal main ❯
   ```

   *(Blue path, Magenta `main`, Green `❯`)*

3. **Git Repository (Staged + Unstaged Changes):**

   ```text
   ~/code/one-monokai-terminal main +* ❯
   ```

   *(Blue path, Magenta `main`, Green `+`, Red `*`, Green `❯`)*

4. **Non-Zero Exit Code & Slow Command (`>= 3s`) + Virtualenv:**

   ```text
   ~/code/one-monokai-terminal main * ❯                           (venv) 12.4s
   ```

   *(Red `❯` on left; Yellow `(venv)` and Bright-Black `12.4s` on right)*

5. **SSH Session or Root:**

   ```text
   user@host ~/code/one-monokai-terminal main ❯
   ```

   *(Cyan `user@host`, Blue path, Magenta `main`, Green `❯`)*

#### `psvar` Slot Allocation

Using `psvar` keeps `PROMPT` static and free of `PROMPT_SUBST`:

| Slot | Escape | Content | Color in Prompt |
| :--- | :--- | :--- | :--- |
| `psvar[1]` | `%1v` | SSH/root prefix (`user@host`) or empty | `%F{6}` (Cyan) |
| `psvar[2]` | `%2v` | Git branch (`main`) or empty | `%F{5}` (Magenta) |
| `psvar[3]` | `%3v` | Git staged marker (`+`) or empty | `%F{2}` (Green) |
| `psvar[4]` | `%4v` | Git unstaged marker (`*`) or empty | `%F{1}` (Red) |
| `psvar[5]` | `%5v` | Formatted command duration (`12.4s`) or empty | `%F{8}` (Bright Black) |
| `psvar[6]` | `%6v` | Active virtualenv name (`venv`, formatted as `(%6v)`) or empty | `%F{3}` (Yellow) |
| `psvar[7]` | `%7v` | Git action state (`rebase`, `merge`, etc.) or empty | `%F{3}` (Yellow) |

Exit status uses Zsh's native conditional ternary escape: `%(?.%F{2}.%F{1})${_one_monokai_symbol}%f`.

#### `zstyle` Configuration Reference

| Key (`:prompt:one-monokai:*`) | Default | Description |
| :--- | :--- | :--- |
| `symbol` | `❯` | Prompt character |
| `ascii-only` | `false` | Forces `>` prompt symbol, `+`/`*` git markers, `.../` truncation |
| `dir-truncate-depth` | `3` | Number of trailing path segments shown before `…/` |
| `git-dirty` | `true` | Enable `vcs_info` `check-for-changes` (`+`/`*`) |
| `show-rprompt` | `true` | Enable `RPROMPT` (duration + virtualenv) |
| `cmd-duration-threshold` | `3` | Minimum seconds before showing execution duration |
| `show-venv` | `true` | Show `$VIRTUAL_ENV` / `$CONDA_DEFAULT_ENV` in `RPROMPT` |
| `lscolors` | `true` | Auto-load `zsh/extras/lscolors.zsh` from plugin/theme entrypoints |

#### Cleanup Contract

`prompt_one-monokai_cleanup` must:

1. Remove `prompt_one-monokai_precmd` and `prompt_one-monokai_preexec` via `add-zsh-hook -d`.
2. Reset `PROMPT`, `RPROMPT`, and `psvar=()`.
3. Unset all `_one_monokai_*` variables and `unfunction` all `_one_monokai_*` and `prompt_one-monokai_*` helpers (restoring `autoload -Uz prompt_one-monokai_setup`).

### 6.3 Component C: `lscolors.zsh` & `syntax-highlighting.zsh`

#### BSD `LSCOLORS` (macOS `/bin/ls`)

Set `export CLICOLOR=1` and `export LSCOLORS="ExFxCxDxBxegedabagaced"` (22 characters = 11 foreground/background pairs, using lowercase/uppercase ANSI-16 letters `a`–`h`/`x`):

| Pair Index | File Type | Code | Rendered Meaning (One Monokai ANSI) |
| :--- | :--- | :--- | :--- |
| 1 | Directory | `Ex` | Bold Blue (`#61afef`) on default bg |
| 2 | Symbolic link | `Fx` | Bold Magenta (`#c678dd`) on default bg |
| 3 | Socket | `Cx` | Bold Green (`#98c379`) on default bg |
| 4 | Pipe (FIFO) | `Dx` | Bold Yellow (`#e5c07b`) on default bg |
| 5 | Executable | `Bx` | Bold Red (`#e06c75`) on default bg |
| 6 | Block special | `eg` | Blue on Cyan bg |
| 7 | Character special | `ed` | Blue on Yellow bg |
| 8 | Executable with setuid | `ab` | Black on Red bg |
| 9 | Executable with setgid | `ag` | Black on Cyan bg |
| 10 | Directory writable to others, sticky | `ac` | Black on Green bg |
| 11 | Directory writable to others, no sticky | `ad` | Black on Yellow bg |

Also export matching `LS_COLORS` (if unset) and set `zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"` so Zsh completion menus share identical colors.

#### Opt-In `zsh-syntax-highlighting` & `zsh-autosuggestions` Presets

In `zsh/extras/syntax-highlighting.zsh` (loaded only if the user sources it or enables via `zstyle`), configure `ZSH_HIGHLIGHT_STYLES` using ANSI-16 indices:

| Token Style | Value | One Monokai Mapping |
| :--- | :--- | :--- |
| `default` / `unknown-token` | `none` / `fg=1,bold` | Default fg / Error Red |
| `reserved-word` | `fg=1` | Keyword Red (`#e06c75`) |
| `builtin`, `function`, `alias`, `command` | `fg=2` | Function Green (`#98c379`) |
| `precommand` | `fg=2,underline` | Green underline |
| `hashed-command` | `fg=2` | Function Green |
| `path` | `fg=6,underline` | Cyan (`#56b6c2`) |
| `globbing` | `fg=4` | Blue (`#61afef`) |
| `single-quoted-argument`, `double-quoted-argument` | `fg=3` | String Yellow (`#e5c07b`) |
| `dollar-quoted-argument`, `back-quoted-argument` | `fg=5` | Magenta (`#c678dd`) |
| `assign`, `commandseparator`, `redirection` | `fg=6` | Operator Cyan (`#56b6c2`) |
| `comment` | `fg=8` | Comment Bright Black (`#7f848e`) |
| `ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE` | `fg=8` | Muted Slate (`#7f848e`) |

### 6.4 Component D: Homebrew Packaging & Release Automation

- **Formula Generator (`scripts/render-homebrew-formula.py`):**
  - Renders `OneMonokaiTerminal < Formula` from validated `--tag`, `--repo`, `--url`, and `--sha256` / `--tarball` / `--placeholder` inputs.
  - Checked-in reference template lives at `packaging/homebrew/one-monokai-terminal.rb` (outside top-level `Formula/` so the main repo is not mistaken for a tap).
- **Installed Formula Layout & Caveats:**
  - `pkgshare.install` installs `one-monokai.zsh-theme`, `one-monokai.plugin.zsh`, `palette`, `scripts`, `terminal`, and `zsh`.
  - `zsh_function.install_symlink pkgshare/"zsh/functions/prompt_one-monokai_setup"` exposes `prompt one-monokai` on Homebrew's `zsh/site-functions` path.
  - `caveats` prints the `open` command for `OneMonokai.terminal` and the `.zshrc` snippet without automatically modifying user dotfiles or `Terminal.app` defaults.
  - `test do` verifies `plutil -lint` on `OneMonokai.terminal`, sourcing `one-monokai.zsh-theme`, and `promptinit` discovery.
- **Release Workflow (`.github/workflows/deploy.yml`):**
  - Triggered on `v*` tags pushed on `main`; builds/tests the profile, uploads `OneMonokai.terminal`, `one-monokai-terminal-<tag>.tar.gz`, and `SHA256SUMS.txt` to GitHub Releases (with generated release notes), and runs `update-homebrew-tap` on stable releases (using `HOMEBREW_TAP_TOKEN`) to open a pull request updating `Formula/one-monokai-terminal.rb` in `EndlessTrax/homebrew-tap` for human review.

---

## 7. Verification, Testing & CI Plan

### 7.1 Automated CI Pipeline (`.github/workflows/ci.yml` on `macos-latest`)

1. **Plist Syntax Validation:**
   - `plutil -lint terminal/OneMonokai.terminal`
   - Rebuild check: run `swift scripts/build-terminal.swift --output /tmp/OneMonokai.test.terminal` and verify deterministic output / schema validity.
2. **Python Verification Suite (`python3 -m unittest discover -s tests -v`):**
   - `tests/test_terminal_plist.py`: Loads `terminal/OneMonokai.terminal` via `plistlib`, unarchives every one of the 21 `<data>` color blobs, asserts sRGB color space and accuracy against `palette/one-monokai.json` within `<= 1/255` tolerance, and confirms the `Font` key is omitted.
   - `tests/test_homebrew_formula.py`: Verifies `scripts/render-homebrew-formula.py` rendering, SHA-256 tarball computation, input validation, reference formula parity with `ruby -c`, and a simulated Homebrew Cellar/`HOMEBREW_PREFIX` symlink install layout.
3. **Zsh Syntax Check:**
   - `zsh -n` across `one-monokai.plugin.zsh`, `one-monokai.zsh-theme`, `zsh/functions/prompt_one-monokai_setup`, `zsh/extras/*.zsh`, and `scripts/preview.zsh`.
4. **Clean `zsh -f` Behavioral Suite (`tests/test_zsh_prompt.zsh`):**
   - Tests `promptinit` loading (`autoload -Uz promptinit && promptinit && prompt one-monokai`).
   - Tests `one-monokai.zsh-theme` and `one-monokai.plugin.zsh` loading in isolated `zsh -f` subshells.
   - Verifies Git branch, staged `+`, and unstaged `*` detection in a temporary `git init` repository, including a branch name with `$()` / `%` characters to confirm no `PROMPT_SUBST` injection.
   - Verifies exit-code switching (0 vs non-zero), `NO_COLOR=1` / `TERM=dumb` degradation, and automatic ASCII `>` fallback under a non-UTF-8 locale (`LC_ALL=C`).
   - Verifies `prompt_one-monokai_cleanup` leaves zero `_one_monokai_*` functions, variables, or hooks behind.
5. **Startup Latency Smoke Test:**
   - Measures `zsh -f` theme load time (`< 50 ms` CI threshold, `< 10 ms` target).

### 7.2 Manual macOS `Terminal.app` QA Checklist

- [ ] Open `terminal/OneMonokai.terminal` in `Terminal.app` on macOS and verify background matches `#282c34` in **Digital Color Meter** (in sRGB mode).
- [ ] Run `zsh scripts/preview.zsh` and visually verify all 16 ANSI color swatches, bold vs regular text (`UseBrightBold = false`), cursor visibility (`#f8f8f0`), and selection highlight (`#3e4451`).
- [ ] Confirm `❯`, `…`, `+`, `*` glyphs render cleanly in stock `SF Mono` and `Menlo` with zero missing-glyph boxes.
- [ ] Confirm prompt readability under both macOS Light Mode and Dark Mode appearances.

---

## 8. Implementation Roadmap & Open Decisions

### 8.1 Phased Implementation Plan

1. **Phase 1 — Palette & `.terminal` Generator:** Create `palette/one-monokai.json`, `scripts/build-terminal.swift`, generated `terminal/OneMonokai.terminal`, and `tests/test_terminal_plist.py`.
2. **Phase 2 — Core Zsh Prompt & Entrypoints:** Implement `zsh/functions/prompt_one-monokai_setup`, `one-monokai.plugin.zsh`, and `one-monokai.zsh-theme`.
3. **Phase 3 — Shell Ecosystem Extras:** Implement `zsh/extras/lscolors.zsh` and `zsh/extras/syntax-highlighting.zsh`.
4. **Phase 4 — Homebrew Packaging, Preview & Test Suite:** Implement `scripts/render-homebrew-formula.py`, `packaging/homebrew/one-monokai-terminal.rb`, `scripts/preview.zsh`, `tests/test_homebrew_formula.py`, and `tests/test_zsh_prompt.zsh`.
5. **Phase 5 — Documentation, CI & Release:** Add `.github/workflows/ci.yml`, `.github/workflows/deploy.yml`, `LICENSE`, `README.md` (with screenshots), `CONTRIBUTING.md`, and tag `v1.0.0` (with GitHub Release notes and Homebrew tap automation).

### 8.2 Finalized Design Decisions

All v1 design decisions have been confirmed:

| # | Decision | Confirmed Choice | Rationale |
| :--- | :--- | :--- | :--- |
| **1** | **Bright Magenta (`ANSIBrightMagentaColor`)** | `#c678dd` | Prioritizes WCAG AA readability (~5.0:1) over upstream `#7e0097` (~1.7:1); no `--strict-upstream` override in v1 |
| **2** | **ANSI Blue (`ANSIBlueColor` & `ANSIBrightBlueColor`)** | `#61afef` | Uses One Monokai's signature editor blue (~6.2:1 contrast) over upstream `terminal.ansiBlue` (`#528bff`) |
| **3** | **Default Prompt Symbol** | `❯` (U+276F) | Follows modern Zsh community standards (`Pure`/`Starship`) with automatic ASCII `>` fallback on non-UTF-8/`TERM=dumb` and `zstyle` override |
| **4** | **Default Font in `.terminal` Profile** | Omitted in v1 | Preserves each user's existing `Terminal.app` font and size; optional font presets deferred to a future enhancement |
| **5** | **Project Naming** | `one-monokai-terminal` / `One Monokai` / `one-monokai` | GitHub repo (`one-monokai-terminal`), Terminal.app profile (`One Monokai` / `OneMonokai.terminal`), Zsh theme ID (`one-monokai`) — verified clear of GitHub/OMZ/Homebrew collisions |
