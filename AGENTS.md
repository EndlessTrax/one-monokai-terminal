# AGENTS.md

Repository governance and engineering standards for all AI coding assistants and human contributors. Keep this file concise; place deep design docs under `docs/`.

## 1. Architecture-First Workflow

- **Plan before editing:** For any change touching more than 2 files, modifying public interfaces, or altering data schemas, present a concise implementation plan (affected files, interfaces, invariants, and rollback/test strategy) and wait for human approval before editing.
- **Minimal, modular diffs:** Keep changes tightly scoped to the requested task. Do not refactor unrelated code or reformat untouched files.
- **Explicit trade-offs:** Call out failure modes, compatibility edge cases (macOS `Terminal.app`, stock Apple-shipped `zsh`, non-UTF-8 locales, `NO_COLOR`), dependency impacts, and backwards-compatibility impacts explicitly.

## 2. Project & Shell Standards

- **Single source of truth:** All color values live in `palette/one-monokai.json`. Never hand-edit `terminal/OneMonokai.terminal`; regenerate it with `swift scripts/build-terminal.swift --palette palette/one-monokai.json --output terminal/OneMonokai.terminal` so all 21 `NSKeyedArchiver` color blobs keep explicit sRGB metadata and the `Font` key stays omitted.
- **Zsh hygiene:** Begin functions and anonymous blocks with `emulate -L zsh`; register hooks exclusively via `add-zsh-hook` (never define bare `precmd()` or `preexec()`); use `psvar` (`%1v`–`%7v`) instead of `PROMPT_SUBST`; prefix internal helpers/variables with `_one_monokai_` and keep `prompt_one-monokai_cleanup` complete; avoid runtime subprocesses in prompt hooks.
- **ANSI-16 & accessibility:** Use `%F{0..15}` color slots rather than 24-bit TrueColor escapes, and preserve graceful degradation for `NO_COLOR`, `TERM=dumb`, `< 8` color terminals, and non-UTF-8 locales.
- **Verification required:** Before finishing a task, run all local checks on macOS and confirm zero failures:
  - `plutil -lint terminal/OneMonokai.terminal`
  - Deterministic rebuild check via `swift scripts/build-terminal.swift --palette palette/one-monokai.json --output /tmp/OneMonokai.ci.terminal && plutil -lint /tmp/OneMonokai.ci.terminal && diff -u terminal/OneMonokai.terminal /tmp/OneMonokai.ci.terminal`
  - `python3 -m unittest discover -s tests -v`
  - `./tests/test_zsh_prompt.zsh`
  - Keep Markdown changes clean under `.markdownlint-cli2.yaml` (enforced in CI via `lint-markdown`).

## 3. Git & Signed Conventional Commits

- **Conventional Commits required:** Format all commits as `<type>(<scope>): <imperative summary>` where `<type>` is one of `feat`, `fix`, `refactor`, `docs`, `test`, `perf`, `build`, `ci`, or `chore`.
- **Signed commits only:** All commits must be cryptographically signed (`git commit -S` with GPG or SSH signing configured). Never pass `--no-gpg-sign` or `--no-verify` to bypass hooks or signing.
- **Branch hygiene:** Never commit directly to `main` or `master`, and never run destructive Git commands (`git push --force`, `git reset --hard`, `git clean -fd`) without explicit human authorization.

## 4. Security & Manual PR Review Gates

- **Zero secrets:** Never commit API keys, tokens, `.env` files, or credentials. Verify `.gitignore` before staging new config files.
- **Human review gate:** Every change must be reviewed manually by a human before merge. Agents must **never** auto-merge pull requests, approve PRs, or resolve human review threads.
- **PR handoff summary:** When finishing a task, provide:
  1. Summary of architectural decisions and files changed.
  2. Exact verification commands run and their real observed output (never fabricate test results).
  3. Any remaining risks, assumptions, or follow-up items for the human reviewer.
