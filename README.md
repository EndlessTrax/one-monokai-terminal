# One Monokai for macOS Terminal.app & Zsh

A faithful, zero-dependency port of Joshua Azemoh's [**One Monokai**](https://github.com/azemoh/vscode-one-monokai) VS Code theme for **stock macOS `Terminal.app`** and **stock Apple-shipped `zsh`**.

![One Monokai Terminal Preview](docs/preview.png)

---

## Features

- **Exact sRGB `Terminal.app` Profile (`terminal/OneMonokai.terminal`):** Generated with `NSColor(srgbRed:green:blue:alpha:)` and `NSKeyedArchiver` so macOS Display P3 screens render exact One Monokai colors without gamma shifts.
- **Preserves Your Font:** Intentionally omits the `Font` key so importing `OneMonokai.terminal` keeps your existing font and size.
- **ANSI-16-First Native Zsh Prompt (`one-monokai`):** Because `Terminal.app` does not support 24-bit TrueColor escapes, the prompt strictly uses ANSI-16 slots (`%F{0..15}`) so every segment renders at exact One Monokai hex values.
- **Built-in Zsh `vcs_info` Git Status:** Shows current branch, staged (`+`), unstaged (`*`), and repository action state (`merge`, `rebase`, etc.) with zero external prompt binaries.
- **Zsh Community Best Practices:** Uses `add-zsh-hook`, `psvar` instead of `PROMPT_SUBST` (preventing expansion of `$()` or `%` in branch/directory names), `emulate -L zsh`, `prompt_one-monokai_cleanup`, and Zsh Plugin Standard `$ZERO` resolution.
- **Shell Ecosystem Harmony:** Includes macOS BSD `LSCOLORS`, matching GNU `LS_COLORS`, Zsh completion `list-colors`, and opt-in presets for `zsh-syntax-highlighting` and `zsh-autosuggestions`.
- **Graceful Degradation:** Honors [`NO_COLOR`](https://no-color.org/), `TERM=dumb`, `< 8` color terminals, and non-UTF-8 locales (automatic fallback from `❯` / `…` to `>` / `...`).
- **Simple, Non-Invasive Setup:** Install via Homebrew or a plain `git clone`—never modifies your `.zshrc` or `Terminal.app` defaults automatically.

---

## Color Palette

Derived from [`azemoh/vscode-one-monokai`](https://github.com/azemoh/vscode-one-monokai) (`palette/one-monokai.json`):

### Base UI Colors

| Terminal.app Key | Hex | Role |
| :--- | :--- | :--- |
| `BackgroundColor` | `#282c34` | Background (`editor.background`) |
| `TextColor` | `#abb2bf` | Default foreground (`terminal.foreground`) |
| `TextBoldColor` | `#d7dae0` | Bold text (`UseBrightBold` disabled) |
| `CursorColor` | `#f8f8f0` | Cursor (`editorCursor.foreground`) |
| `SelectionColor` | `#3e4451` | Selection highlight (`editor.selectionBackground`) |

### ANSI 0–15 Colors

| Slot | Color | Standard Hex | Bright Slot | Bright Hex |
| :--- | :--- | :--- | :--- | :--- |
| `0` / `8` | Black | `#2d3139` | Bright Black | `#7f848e` |
| `1` / `9` | Red | `#e06c75` | Bright Red | `#f44747` |
| `2` / `10` | Green | `#98c379` | Bright Green | `#98c379` |
| `3` / `11` | Yellow | `#e5c07b` | Bright Yellow | `#e5c07b` |
| `4` / `12` | Blue | `#61afef` | Bright Blue | `#61afef` |
| `5` / `13` | Magenta | `#c678dd` | Bright Magenta | `#c678dd` |
| `6` / `14` | Cyan | `#56b6c2` | Bright Cyan | `#56b6c2` |
| `7` / `15` | White | `#d7dae0` | Bright White | `#d7dae0` |

**Two intentional readability adaptations from upstream `vscode-one-monokai`:**

1. **`ANSIBlueColor` & `ANSIBrightBlueColor` (`#61afef`):** Uses One Monokai's signature editor blue (`~6.2:1` contrast) rather than upstream's darker `terminal.ansiBlue` (`#528bff`).
2. **`ANSIBrightMagentaColor` (`#c678dd`):** Replaces upstream's `#7e0097` (`~1.7:1` contrast against `#282c34`) for WCAG AA readability.

---

## Installation

### Option 1: Homebrew (Recommended)

1. Install the formula from `EndlessTrax/homebrew-tap`:

   ```sh
   brew install EndlessTrax/tap/one-monokai-terminal
   ```

2. Import the `Terminal.app` profile:

   ```sh
   open "$(brew --prefix)/share/one-monokai-terminal/terminal/OneMonokai.terminal"
   ```

   Then in **Terminal → Settings → Profiles**, select **One Monokai** and click **Default**.

3. Enable the Zsh prompt theme by adding to `${ZDOTDIR:-$HOME}/.zshrc`:

   ```zsh
   source "$(brew --prefix)/share/one-monokai-terminal/one-monokai.zsh-theme"
   ```

> [!TIP]
> Run `brew info one-monokai-terminal` to copy the literal path (for example under `/opt/homebrew` or `/usr/local`) so your `.zshrc` avoids calling `$(brew --prefix)` on every shell startup.

---

### Option 2: Manual (`git clone`)

1. Clone the repository:

   ```sh
   git clone https://github.com/EndlessTrax/one-monokai-terminal.git \
     ~/.local/share/one-monokai-terminal
   ```

2. Import the `Terminal.app` profile (or download `OneMonokai.terminal` standalone from [GitHub Releases](https://github.com/EndlessTrax/one-monokai-terminal/releases)):

   ```sh
   open ~/.local/share/one-monokai-terminal/terminal/OneMonokai.terminal
   ```

   Then in **Terminal → Settings → Profiles**, select **One Monokai** and click **Default**.

3. Enable the Zsh prompt theme by adding to `${ZDOTDIR:-$HOME}/.zshrc`:

   ```zsh
   source ~/.local/share/one-monokai-terminal/one-monokai.zsh-theme
   ```

---

<details>
<summary>Alternative Zsh loaders (native <code>promptinit</code>, Oh My Zsh, and plugin managers)</summary>

#### Native Zsh `promptinit`

Add the function directory to `$fpath` (does not auto-load `LSCOLORS` unless sourced separately):

```zsh
# Homebrew
fpath=("$(brew --prefix)/share/zsh/site-functions" $fpath)
# Or manual clone
# fpath=(~/.local/share/one-monokai-terminal/zsh/functions $fpath)

autoload -Uz promptinit && promptinit
prompt one-monokai
```

#### Oh My Zsh

```sh
git clone https://github.com/EndlessTrax/one-monokai-terminal.git \
  "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/one-monokai-terminal"
ln -sfn "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/one-monokai-terminal/one-monokai.zsh-theme" \
  "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/one-monokai.zsh-theme"
```

Then set `ZSH_THEME="one-monokai"` in `~/.zshrc`.

#### Zsh Plugin Managers (`one-monokai.plugin.zsh`)

- **Antidote** (`~/.zsh_plugins.txt`): `EndlessTrax/one-monokai-terminal`
- **Zinit**: `zinit light EndlessTrax/one-monokai-terminal`
- **Sheldon** (`~/.config/sheldon/plugins.toml`):

  ```toml
  [plugins.one-monokai]
  github = "EndlessTrax/one-monokai-terminal"
  ```

</details>

---

## Optional Extras

- **BSD `LSCOLORS`, GNU `LS_COLORS`, and Zsh Completion Colors:**
  Automatically loaded by `one-monokai.plugin.zsh` and `one-monokai.zsh-theme`. To opt out:

  ```zsh
  zstyle ':prompt:one-monokai:*' lscolors false
  ```

  *(If you use native `promptinit` and want `lscolors`, source `$(brew --prefix)/share/one-monokai-terminal/zsh/extras/lscolors.zsh` or `~/.local/share/one-monokai-terminal/zsh/extras/lscolors.zsh`.)*

- **`zsh-syntax-highlighting` & `zsh-autosuggestions` Presets:**

  ```zsh
  # Homebrew
  source "$(brew --prefix)/share/one-monokai-terminal/zsh/extras/syntax-highlighting.zsh"
  # Manual clone
  # source ~/.local/share/one-monokai-terminal/zsh/extras/syntax-highlighting.zsh
  ```

---

## Configuration (`zstyle`)

Set any option in your `.zshrc` **before** loading the theme:

| `zstyle ':prompt:one-monokai:*'` Key | Default | Description |
| :--- | :--- | :--- |
| `symbol` | `❯` | Prompt symbol (UTF-8 default) |
| `ascii-only` | `false` | Force `>`, `.../`, `+`, `*` ASCII characters |
| `dir-truncate-depth` | `3` | Trailing path segments kept before `…/` (`0` disables truncation) |
| `git-dirty` | `true` | Enable `vcs_info` staged (`+`) and unstaged (`*`) checks |
| `show-rprompt` | `true` | Show right prompt (execution duration + virtualenv) |
| `cmd-duration-threshold` | `3` | Minimum seconds before displaying command duration |
| `show-venv` | `true` | Display `$VIRTUAL_ENV` or `$CONDA_DEFAULT_ENV` in `RPROMPT` |
| `lscolors` | `true` | Auto-load `zsh/extras/lscolors.zsh` from plugin/theme entrypoints |

Example:

```zsh
zstyle ':prompt:one-monokai:*' dir-truncate-depth 2
zstyle ':prompt:one-monokai:*' cmd-duration-threshold 2
```

---

## Preview & Diagnostics

Run the built-in previewer to inspect all 16 ANSI swatches, bold behavior, and prompt states:

```zsh
# Homebrew
zsh "$(brew --prefix)/share/one-monokai-terminal/scripts/preview.zsh"

# Manual clone
~/.local/share/one-monokai-terminal/scripts/preview.zsh
```

---

## Uninstall

1. Remove the `one-monokai` lines from `${ZDOTDIR:-$HOME}/.zshrc`.
2. Uninstall the package or clone:

   ```sh
   # Homebrew
   brew uninstall one-monokai-terminal

   # Manual clone
   rm -rf ~/.local/share/one-monokai-terminal
   ```

3. Optionally switch your default profile and delete **One Monokai** in **Terminal → Settings → Profiles**.

---

## Development & Testing

`palette/one-monokai.json` is the single source of truth for the Terminal.app color profile.

```sh
# Rebuild terminal/OneMonokai.terminal from palette/one-monokai.json
swift scripts/build-terminal.swift

# Lint XML plist
plutil -lint terminal/OneMonokai.terminal

# Verify sRGB NSColor blobs, profile metadata & Homebrew formula generation
python3 -m unittest discover -s tests -v

# Run Zsh prompt, extras & latency tests
./tests/test_zsh_prompt.zsh
```

See [CONTRIBUTING.md](CONTRIBUTING.md), [AGENTS.md](AGENTS.md), [SECURITY.md](SECURITY.md), and [docs/DESIGN_AND_REQUIREMENTS.md](docs/DESIGN_AND_REQUIREMENTS.md) for architecture, coding conventions, governance, and security policy.

---

## Credits & License

- **Upstream Theme:** [vscode-one-monokai](https://github.com/azemoh/vscode-one-monokai) by Joshua Azemoh (MIT License)
- **Foundations:** Atom One Dark & Monokai
- **License:** [MIT](LICENSE)
