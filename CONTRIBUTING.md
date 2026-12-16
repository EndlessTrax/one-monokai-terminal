# Contributing to one-monokai-terminal

Contributions are welcome! Please review this guide alongside [AGENTS.md](AGENTS.md) and [SECURITY.md](SECURITY.md) before opening a pull request so the repository stays fast, dependency-free, and compatible with stock macOS `Terminal.app` and `zsh`.

## Single Source of Truth

All color values live in `palette/one-monokai.json`. Never hand-edit `terminal/OneMonokai.terminal` directly—regenerate it via Swift so all 21 `NSKeyedArchiver` color blobs keep explicit sRGB metadata:

```sh
swift scripts/build-terminal.swift \
  --palette palette/one-monokai.json \
  --output terminal/OneMonokai.terminal
```

## Coding Conventions

### Zsh (`zsh/`, `one-monokai.plugin.zsh`, `one-monokai.zsh-theme`, `scripts/preview.zsh`)

- **Option Isolation:** Begin functions and anonymous blocks with `emulate -L zsh`.
- **Hooks:** Register hooks exclusively via `add-zsh-hook` (`precmd` / `preexec`); never define bare `precmd()` or `preexec()`.
- **No `PROMPT_SUBST`:** Use `psvar` (`%1v`–`%7v`) for dynamic prompt segments so directory or branch names containing `$()` or `%` are never evaluated.
- **Namespace Hygiene & Cleanup:** Prefix internal helpers/variables with `_one_monokai_` and keep `prompt_one-monokai_cleanup` complete so `prompt off` leaves no hooks, variables, or functions behind.
- **No Runtime Subprocesses in Hooks:** Use Zsh builtins and parameter expansions (`zsh/datetime`, `vcs_info`, `print -r --`) rather than spawning `sed`, `awk`, or `tput`.
- **ANSI-16 Only:** Use `%F{0..15}` color slots instead of 24-bit TrueColor hex codes (`#rrggbb`), which `Terminal.app` downsamples inaccurately.
- **Accessibility:** Respect `NO_COLOR`, `TERM=dumb`, `< 8` color terminals, and non-UTF-8 locales.

## Verification Checklist

Run every check locally on macOS before opening a pull request:

```sh
plutil -lint terminal/OneMonokai.terminal
python3 -m unittest discover -s tests -v
./tests/test_zsh_prompt.zsh
```

## Releasing & Homebrew Tap

Stable tags (`vX.Y.Z`) pushed on `main` trigger [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) to build and publish the GitHub Release and open a pull request updating `Formula/one-monokai-terminal.rb` in [`EndlessTrax/homebrew-tap`](https://github.com/EndlessTrax/homebrew-tap) for review.

### One-Time Tap Setup

1. Ensure `EndlessTrax/homebrew-tap` exists on GitHub with an initial commit on `main`.
2. Create a fine-grained GitHub Personal Access Token with **Contents: Read and write** and **Pull requests: Read and write** permissions scoped to `EndlessTrax/homebrew-tap`.
3. Save that token as the `HOMEBREW_TAP_TOKEN` repository secret in `EndlessTrax/one-monokai-terminal`.

### Manual Formula Rendering

A reference template is tracked at [`packaging/homebrew/one-monokai-terminal.rb`](packaging/homebrew/one-monokai-terminal.rb). To render an updated formula locally from a release tarball:

```sh
python3 scripts/render-homebrew-formula.py \
  --tag v1.0.0 \
  --tarball dist/one-monokai-terminal-v1.0.0.tar.gz \
  --output Formula/one-monokai-terminal.rb
ruby -c Formula/one-monokai-terminal.rb
```
