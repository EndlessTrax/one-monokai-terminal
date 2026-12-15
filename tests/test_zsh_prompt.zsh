#!/usr/bin/env zsh
# Automated Zsh prompt, extras, and latency test suite.
# Runs isolated zsh -f subshells with zero external test framework dependencies.

emulate -L zsh

REPO_ROOT="${0:A:h:h}"
typeset -i PASS_COUNT=0
typeset -i FAIL_COUNT=0

run_test() {
  local name="$1"
  local fn="$2"
  local output
  if output=$($fn 2>&1); then
    (( PASS_COUNT++ ))
    print -r -- "[PASS] $name"
    [[ -n "$output" ]] && print -r -- "$output" | sed 's/^/       /'
  else
    (( FAIL_COUNT++ ))
    print -r -- "[FAIL] $name"
    [[ -n "$output" ]] && print -r -- "$output" | sed 's/^/       /'
  fi
}

test_zsh_syntax() {
  local -a files=(
    "$REPO_ROOT/zsh/functions/prompt_one-monokai_setup"
    "$REPO_ROOT/one-monokai.plugin.zsh"
    "$REPO_ROOT/one-monokai.zsh-theme"
    "$REPO_ROOT/zsh/extras/lscolors.zsh"
    "$REPO_ROOT/zsh/extras/syntax-highlighting.zsh"
    "$REPO_ROOT/scripts/preview.zsh"
    "$REPO_ROOT/tests/test_zsh_prompt.zsh"
  )
  local f
  for f in "${files[@]}"; do
    zsh -n "$f" || return 1
  done
}

test_promptinit_lifecycle() {
  TERM=xterm-256color REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
fpath=("$REPO_ROOT/zsh/functions" $fpath)
autoload -Uz promptinit && promptinit

[[ " $prompt_themes " == *" one-monokai "* ]]
prompt -h one-monokai | grep -q "One Monokai Zsh Prompt Theme"

prompt one-monokai
[[ "$PROMPT" == *"%F{4}"* && "$PROMPT" == *"❯"* ]]
[[ ${precmd_functions[(Ie)prompt_one-monokai_precmd]} -gt 0 ]]
[[ ${preexec_functions[(Ie)prompt_one-monokai_preexec]} -gt 0 ]]

prompt off
[[ ${precmd_functions[(Ie)prompt_one-monokai_precmd]} -eq 0 ]]
[[ ${preexec_functions[(Ie)prompt_one-monokai_preexec]} -eq 0 ]]
[[ -z "${(M)${(k)parameters}:#_one_monokai_*}" ]]
[[ -z "${(M)${(k)functions}:#_one_monokai_*}" ]]

prompt one-monokai
[[ ${precmd_functions[(Ie)prompt_one-monokai_precmd]} -gt 0 ]]
prompt_one-monokai_precmd
EOF
}

test_entrypoints_and_symlink_resolution() {
  local tmp
  tmp=$(mktemp -d)
  trap "rm -rf '$tmp'" EXIT

  ln -s "$REPO_ROOT/one-monokai.plugin.zsh" "$tmp/linked.plugin.zsh"
  ln -s "$REPO_ROOT/one-monokai.zsh-theme" "$tmp/linked.zsh-theme"

  local entry
  for entry in \
    "$REPO_ROOT/one-monokai.plugin.zsh" \
    "$REPO_ROOT/one-monokai.zsh-theme" \
    "$tmp/linked.plugin.zsh" \
    "$tmp/linked.zsh-theme"
  do
    TERM=xterm-256color ENTRY="$entry" zsh -f -s <<'EOF' || return 1
set -e
source "$ENTRY"
[[ "$PROMPT" == *"%F{4}"* && "$PROMPT" == *"❯"* ]]
[[ ${precmd_functions[(Ie)prompt_one-monokai_precmd]} -gt 0 ]]
EOF
  done
}

test_git_states_action_and_injection_safety() {
  TERM=xterm-256color REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
tmp=$(mktemp -d)
trap "rm -rf '$tmp'" EXIT

source "$REPO_ROOT/one-monokai.plugin.zsh"
cd "$tmp"
git init -q -b main
git config user.email test@example.com
git config user.name Test
git config commit.gpgsign false

print -r -- "base" > file.txt
git add file.txt
git commit -q -m "base"

# Clean repo
prompt_one-monokai_precmd
[[ "${psvar[2]}" == "main" && -z "${psvar[3]}" && -z "${psvar[4]}" && -z "${psvar[7]}" ]]

# Staged + unstaged
print -r -- "staged" > file.txt
git add file.txt
print -r -- "unstaged" > file.txt
prompt_one-monokai_precmd
[[ "${psvar[2]}" == "main" && "${psvar[3]}" == "+" && "${psvar[4]}" == "*" ]]

# Merge conflict action
git reset --hard -q HEAD
git checkout -q -b other
print -r -- "from-other" > file.txt
git commit -aq -m "other"
git checkout -q main
print -r -- "from-main" > file.txt
git commit -aq -m "main"
git merge other >/dev/null 2>&1 || true
prompt_one-monokai_precmd
[[ "${psvar[2]}" == "main" && "${psvar[7]}" == "merge" ]]
git merge --abort

# Literal branch name safety (no PROMPT_SUBST evaluation)
git checkout -q -b 'feat/$(whoami)%F{1}'
prompt_one-monokai_precmd
[[ "${psvar[2]}" == 'feat/$(whoami)%F{1}' ]]
rendered=${(%):-$PROMPT}
[[ "$rendered" == *'feat/$(whoami)%F{1}'* ]]
EOF
}

test_exit_status_duration_and_venv() {
  TERM=xterm-256color REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
source "$REPO_ROOT/one-monokai.plugin.zsh"

# Exit status ternary check (green on 0, red on non-zero)
true
ok_rendered=${(%):-$PROMPT}
false || err_rendered=${(%):-$PROMPT}
[[ "$ok_rendered" == *$'\e[32m❯'* ]]
[[ "$err_rendered" == *$'\e[31m❯'* ]]

# Duration formatter across <60s, >=60s, >=3600s
_one_monokai_format_duration 12.4
[[ "$REPLY" == "12.4s" ]]
_one_monokai_format_duration 135.2
[[ "$REPLY" == "2m 15s" ]]
_one_monokai_format_duration 3912.9
[[ "$REPLY" == "1h 5m 12s" ]]

# VIRTUAL_ENV and CONDA_DEFAULT_ENV
export VIRTUAL_ENV="/tmp/project/.venv"
prompt_one-monokai_precmd
[[ "${psvar[6]}" == ".venv" ]]
unset VIRTUAL_ENV
export CONDA_DEFAULT_ENV="py312"
prompt_one-monokai_precmd
[[ "${psvar[6]}" == "py312" ]]
EOF
}

test_ssh_and_zstyle_overrides() {
  TERM=xterm-256color REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
zstyle ':prompt:one-monokai:*' symbol '$'
zstyle ':prompt:one-monokai:*' dir-truncate-depth 2
zstyle ':prompt:one-monokai:*' show-rprompt false
zstyle ':prompt:one-monokai:*' show-venv false
zstyle ':prompt:one-monokai:*' cmd-duration-threshold 1.5
zstyle ':prompt:one-monokai:*' git-dirty false
zstyle ':prompt:one-monokai:*' lscolors false

unset CLICOLOR LSCOLORS LS_COLORS 2>/dev/null || true
source "$REPO_ROOT/one-monokai.plugin.zsh"

[[ "$_one_monokai_symbol" == '$' ]]
[[ "$PROMPT" == *"%3~|…/%2~|%~"* ]]
[[ -z "$RPROMPT" ]]
[[ "$_one_monokai_duration_threshold" == "1.5" ]]
[[ "$_one_monokai_git_dirty" -eq 0 ]]
[[ -z "${CLICOLOR:-}" && -z "${LSCOLORS:-}" ]]

export SSH_CONNECTION="10.0.0.1 50000 10.0.0.2 22"
prompt_one-monokai_precmd
[[ "${psvar[1]}" == *@* ]]
EOF

  # ascii-only and dir-truncate-depth 0
  TERM=xterm-256color REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
zstyle ':prompt:one-monokai:*' ascii-only true
zstyle ':prompt:one-monokai:*' dir-truncate-depth 0
source "$REPO_ROOT/one-monokai.plugin.zsh"
[[ "$_one_monokai_symbol" == '>' ]]
[[ "$PROMPT" == *"%F{4}%~%f"* ]]
EOF
}

test_degradation_modes() {
  # NO_COLOR=1
  TERM=xterm-256color NO_COLOR=1 REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
source "$REPO_ROOT/one-monokai.plugin.zsh"
[[ "$PROMPT" != *"%F{"* && "$RPROMPT" != *"%F{"* && "$PROMPT" == *"❯"* ]]
EOF

  # TERM=dumb
  TERM=dumb REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
source "$REPO_ROOT/one-monokai.plugin.zsh"
[[ "$PROMPT" == "%~ > " && -z "$RPROMPT" ]]
[[ ${precmd_functions[(Ie)prompt_one-monokai_precmd]} -eq 0 ]]
EOF

  # Non-UTF-8 locale fallback (LC_ALL=C)
  TERM=xterm-256color LC_ALL=C REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
source "$REPO_ROOT/one-monokai.plugin.zsh"
[[ "$_one_monokai_ascii" -eq 1 && "$_one_monokai_symbol" == ">" ]]
[[ "$PROMPT" == *".../%3~"* ]]
EOF
}

test_extras_lscolors_and_syntax_highlighting() {
  TERM=xterm-256color REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
unset CLICOLOR LSCOLORS LS_COLORS ZSH_HIGHLIGHT_STYLES ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE 2>/dev/null || true
source "$REPO_ROOT/zsh/extras/lscolors.zsh"
[[ "$CLICOLOR" == "1" && "$LSCOLORS" == "ExFxCxDxBxegedabagaced" && ${#LSCOLORS} -eq 22 ]]
[[ "$LS_COLORS" == *"di=1;34"* ]]
typeset -a arr
zstyle -a ':completion:*' list-colors arr
[[ ${arr[(Ie)di=1;34]} -gt 0 ]]

source "$REPO_ROOT/zsh/extras/syntax-highlighting.zsh"
[[ "${ZSH_HIGHLIGHT_STYLES[reserved-word]}" == "fg=1" ]]
[[ "${ZSH_HIGHLIGHT_STYLES[command]}" == "fg=2" ]]
[[ "${ZSH_HIGHLIGHT_STYLES[globbing]}" == "fg=4" ]]
[[ "${ZSH_HIGHLIGHT_STYLES[comment]}" == "fg=8" ]]
[[ "$ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE" == "fg=8" ]]
EOF

  # Preserve pre-existing LS_COLORS and list-colors
  TERM=xterm-256color REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF'
set -e
export LS_COLORS="di=36"
zstyle ':completion:*' list-colors "di=36"
source "$REPO_ROOT/zsh/extras/lscolors.zsh"
[[ "$LS_COLORS" == "di=36" ]]
typeset -a arr
zstyle -a ':completion:*' list-colors arr
[[ "${arr[*]}" == "di=36" ]]
EOF
}

test_startup_latency() {
  zmodload zsh/datetime
  local -F total_ms=0
  local -i i runs=5
  for (( i = 1; i <= runs; i++ )); do
    local -F start=$EPOCHREALTIME
    TERM=xterm-256color zsh -f -c "source '$REPO_ROOT/one-monokai.plugin.zsh'" || return 1
    local -F end=$EPOCHREALTIME
    total_ms=$(( total_ms + (end - start) * 1000.0 ))
  done
  local -F avg_ms=$(( total_ms / runs ))
  local avg_str
  printf -v avg_str '%.2f' "$avg_ms"
  print -r -- "avg zsh -f startup+theme load: ${avg_str}ms (threshold < 50ms)"
  (( avg_ms < 50.0 ))
}

test_preview_script() {
  local out_color out_plain
  out_color=$(TERM=xterm-256color "$REPO_ROOT/scripts/preview.zsh") || return 1
  [[ "$out_color" == *"One Monokai Terminal & Zsh Preview"* && "$out_color" == *"#61afef"* && "$out_color" == *"rendering color=1"* ]] || return 1

  out_plain=$(TERM=xterm-256color NO_COLOR=1 "$REPO_ROOT/scripts/preview.zsh") || return 1
  [[ "$out_plain" == *"rendering color=0"* && "$out_plain" != *$'\e['* ]] || return 1
}

test_rendered_prompt_and_rprompt_formatting() {
  local mode
  for mode in color plain; do
    TERM=xterm-256color NO_COLOR=$([[ "$mode" == "plain" ]] && print -r -- "1" || print -r -- "") \
      MODE="$mode" REPO_ROOT="$REPO_ROOT" zsh -f -s <<'EOF' || return 1
set -e
setopt extended_glob

tmp=$(mktemp -d)
trap "rm -rf '$tmp'" EXIT

strip_sgr() {
  print -r -- "${1//$'\e'\[[0-9;]#m/}"
}

unset SSH_CONNECTION VIRTUAL_ENV CONDA_DEFAULT_ENV
source "$REPO_ROOT/one-monokai.plugin.zsh"

# Non-git directory: no leading space, no '|', empty RPROMPT (no '()')
nongit="$tmp/plain_dir"
mkdir -p "$nongit"
cd "$nongit"
prompt_one-monokai_precmd
expected_path=${(%):-%(4~|…/%3~|%~)}
raw_prompt=${(%):-$PROMPT}
raw_rprompt=${(%):-$RPROMPT}
if [[ "$MODE" == "plain" ]]; then
  [[ "$raw_prompt" != *$'\e['* && "$raw_rprompt" != *$'\e['* ]]
fi
[[ "$(strip_sgr "$raw_prompt")" == "${expected_path} ❯ " ]]
[[ -z "$raw_rprompt" ]]

# Git repository states
repo="$tmp/repo"
mkdir -p "$repo"
cd "$repo"
git init -q -b main
git config user.email test@example.com
git config user.name Test
git config commit.gpgsign false
print -r -- "base" > file.txt
git add file.txt
git commit -q -m "base"

# Clean git repo: no '|' separator, empty RPROMPT
prompt_one-monokai_precmd
expected_path=${(%):-%(4~|…/%3~|%~)}
rendered_prompt=$(strip_sgr "${(%):-$PROMPT}")
raw_rprompt=${(%):-$RPROMPT}
[[ "$rendered_prompt" == "${expected_path} main ❯ " ]]
[[ "$rendered_prompt" != *"|"* ]]
[[ -z "$raw_rprompt" ]]

# Staged only (+)
print -r -- "staged" > file.txt
git add file.txt
prompt_one-monokai_precmd
rendered_prompt=$(strip_sgr "${(%):-$PROMPT}")
[[ "$rendered_prompt" == *" main + ❯ " ]]

# Unstaged only (*)
git reset -q HEAD -- file.txt
prompt_one-monokai_precmd
rendered_prompt=$(strip_sgr "${(%):-$PROMPT}")
[[ "$rendered_prompt" == *" main * ❯ " ]]

# Staged + unstaged (+*)
git add file.txt
print -r -- "unstaged" > file.txt
prompt_one-monokai_precmd
rendered_prompt=$(strip_sgr "${(%):-$PROMPT}")
[[ "$rendered_prompt" == *" main +* ❯ " ]]

# Merge conflict action: '|' appears only when action is active
git reset --hard -q HEAD
git checkout -q -b other
print -r -- "from-other" > file.txt
git commit -aq -m "other"
git checkout -q main
print -r -- "from-main" > file.txt
git commit -aq -m "main"
git merge other >/dev/null 2>&1 || true
prompt_one-monokai_precmd
rendered_prompt=$(strip_sgr "${(%):-$PROMPT}")
[[ "$rendered_prompt" == *" main|merge "* ]]
git merge --abort

# RPROMPT combinations: none, venv only, duration only, both
psvar[5]=""
psvar[6]=""
[[ -z "${(%):-$RPROMPT}" ]]

export VIRTUAL_ENV="/tmp/project/.venv"
prompt_one-monokai_precmd
[[ "$(strip_sgr "${(%):-$RPROMPT}")" == "(.venv)" ]]

unset VIRTUAL_ENV
zmodload zsh/datetime
{ typeset -g _one_monokai_cmd_start=$(( EPOCHREALTIME - 12.4 )); prompt_one-monokai_precmd; }
rendered_rprompt=$(strip_sgr "${(%):-$RPROMPT}")
[[ "$rendered_rprompt" == <->.<->s ]]

export VIRTUAL_ENV="/tmp/project/.venv"
{ typeset -g _one_monokai_cmd_start=$(( EPOCHREALTIME - 12.4 )); prompt_one-monokai_precmd; }
rendered_rprompt=$(strip_sgr "${(%):-$RPROMPT}")
[[ "$rendered_rprompt" == "(.venv) "<->.<->s ]]

# Exact duration + venv string verification
psvar[5]="12.4s"
psvar[6]=".venv"
[[ "$(strip_sgr "${(%):-$RPROMPT}")" == "(.venv) 12.4s" ]]
psvar[6]=""
[[ "$(strip_sgr "${(%):-$RPROMPT}")" == "12.4s" ]]

# SSH context: user@host prefix with single space
unset VIRTUAL_ENV
export SSH_CONNECTION="10.0.0.1 50000 10.0.0.2 22"
prompt_one-monokai_precmd
rendered_prompt=$(strip_sgr "${(%):-$PROMPT}")
expected_ssh="${(%):-%n@%m} "
[[ "$rendered_prompt" == "${expected_ssh}"* && "$rendered_prompt" != "${expected_ssh} "* ]]
EOF
  done
}

run_test "Zsh syntax check (zsh -n)" test_zsh_syntax
run_test "promptinit discovery, help, cleanup & reload" test_promptinit_lifecycle
run_test "Plugin & theme entrypoints (direct + symlink)" test_entrypoints_and_symlink_resolution
run_test "Git states, merge action & literal branch safety" test_git_states_action_and_injection_safety
run_test "Exit status colors, duration formatting & venv" test_exit_status_duration_and_venv
run_test "SSH context & zstyle configuration overrides" test_ssh_and_zstyle_overrides
run_test "NO_COLOR, TERM=dumb & LC_ALL=C degradation" test_degradation_modes
run_test "lscolors.zsh & syntax-highlighting.zsh extras" test_extras_lscolors_and_syntax_highlighting
run_test "Startup latency (< 50ms)" test_startup_latency
run_test "preview.zsh colored & NO_COLOR modes" test_preview_script
run_test "Rendered PROMPT & RPROMPT formatting (color + NO_COLOR)" test_rendered_prompt_and_rprompt_formatting

print ""
print -r -- "Summary: ${PASS_COUNT} passed, ${FAIL_COUNT} failed"
(( FAIL_COUNT == 0 ))
