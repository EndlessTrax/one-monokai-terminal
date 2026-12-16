# Security Policy

## Supported Versions

| Version | Supported |
| :--- | :---: |
| `v1.x` | Yes |

---

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities.

Report security issues privately via GitHub Security Advisories:

- **Report URL:** <https://github.com/EndlessTrax/one-monokai-terminal/security/advisories/new>

Include as much detail as possible: affected `one-monokai-terminal` version or commit, macOS and `zsh --version`, steps to reproduce, and potential impact.

---

## Security Model & Guarantees

Because shell themes execute on every interactive prompt render in arbitrary working directories and Git repositories, the following safeguards are enforced by design:

- **No `PROMPT_SUBST` Injection Surface:** Dynamic prompt segments (SSH/root context, Git branch, staged/unstaged markers, duration, virtualenv, and Git action state) are populated through Zsh's `psvar` array (`%1v`–`%7v`) rather than `setopt PROMPT_SUBST`. Untrusted directory or branch names containing `$()`, backticks, or literal `%` sequences are never evaluated as commands or prompt escapes.
- **No Runtime Network Calls or Ad Hoc Subprocesses:** The Zsh theme and extras make no outbound network requests, collect no telemetry, and do not invoke ad-hoc helpers such as `sed`, `awk`, `tr`, or `tput` inside prompt hooks. The `vcs_info` Git backend may invoke the local `git` executable to inspect repository state; all other prompt formatting relies on stock Zsh builtins (`add-zsh-hook`, `zsh/datetime`, and parameter expansions).
- **Non-Invasive Setup & Isolation:** Installation never edits `~/.zshrc`, `${ZDOTDIR}/.zshrc`, or `Terminal.app` defaults automatically, and uses no SIP-violating `Terminal.app` injections or private framework hooks. Functions isolate shell options with `emulate -L zsh` and clean up all hooks and state via `prompt_one-monokai_cleanup`.
- **Supply-Chain Hardening:**
  - Zero third-party runtime dependencies (stock macOS `Terminal.app` and Apple-shipped `zsh`).
  - Reproducible `terminal/OneMonokai.terminal` generation from `palette/one-monokai.json` verified in CI, with `SHA256SUMS.txt` published alongside every GitHub Release.
  - All third-party GitHub Actions workflows pinned to full 40-character commit SHAs, and release Homebrew tap formula updates opened as pull requests for human review.
