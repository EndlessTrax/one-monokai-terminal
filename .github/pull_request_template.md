## Summary

<!-- Describe what this PR changes and why. -->

## Architectural Decisions & Trade-offs

<!-- Note Terminal.app/Zsh compatibility, failure modes, dependency changes, or backwards-compatibility impacts. -->

## Verification

<!-- Paste exact verification commands run on macOS and their real observed output. -->

- [ ] `plutil -lint terminal/OneMonokai.terminal`
- [ ] Deterministic rebuild (`swift scripts/build-terminal.swift --palette palette/one-monokai.json --output /tmp/OneMonokai.ci.terminal && plutil -lint /tmp/OneMonokai.ci.terminal && diff -u terminal/OneMonokai.terminal /tmp/OneMonokai.ci.terminal`)
- [ ] `python3 -m unittest discover -s tests -v`
- [ ] `./tests/test_zsh_prompt.zsh`

## Checklist

- [ ] Commits are signed (`git commit -S`) and follow Conventional Commits
- [ ] Changes stay scoped to the task without unrelated refactors
- [ ] Relevant documentation updated and passes Markdown lint
