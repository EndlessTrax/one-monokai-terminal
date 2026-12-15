#!/usr/bin/env zsh
# Visual preview and diagnostics for One Monokai on macOS Terminal.app + Zsh.

emulate -L zsh

() {
  emulate -L zsh

  local use_color=1
  if [[ -n "${NO_COLOR:-}" || "${TERM:-}" == "dumb" ]]; then
    use_color=0
  elif zmodload zsh/terminfo 2>/dev/null && (( ${terminfo[colors]:-0} < 8 )); then
    use_color=0
  fi

  local locale="${LC_ALL:-${LC_CTYPE:-${LANG:-}}}"
  local ascii_mode=0
  [[ "${(U)locale}" != *(UTF-8|UTF8)* || "${TERM:-}" == "dumb" ]] && ascii_mode=1

  local arrow='❯'
  local ellipsis='…'
  if (( ascii_mode )); then
    arrow='>'
    ellipsis='...'
  fi

  c_fg() {
    (( use_color )) && print -rn -- "%F{$1}$2%f" || print -rn -- "$2"
  }

  c_bold() {
    (( use_color )) && print -rn -- "%B%F{$1}$2%f%b" || print -rn -- "$2"
  }

  local -a std_names std_hex bright_names bright_hex
  std_names=(Black Red Green Yellow Blue Magenta Cyan White)
  std_hex=('#2d3139' '#e06c75' '#98c379' '#e5c07b' '#61afef' '#c678dd' '#56b6c2' '#d7dae0')
  bright_names=('Bright Black' 'Bright Red' 'Bright Green' 'Bright Yellow' 'Bright Blue' 'Bright Magenta' 'Bright Cyan' 'Bright White')
  bright_hex=('#7f848e' '#f44747' '#98c379' '#e5c07b' '#61afef' '#c678dd' '#56b6c2' '#d7dae0')

  print -P "$(c_bold 4 '=== One Monokai Terminal & Zsh Preview ===')"
  print ""

  print -P "$(c_bold 7 '1. Environment Diagnostics')"
  print -r -- "  TERM:        ${TERM:-unset}"
  print -r -- "  ZSH_VERSION: ${ZSH_VERSION}"
  print -r -- "  ZDOTDIR:     ${ZDOTDIR:-$HOME (default)}"
  print -r -- "  Locale:      ${locale:-unset}"
  print -r -- "  NO_COLOR:    ${NO_COLOR:-unset}"
  print -r -- "  Colors:      ${terminfo[colors]:-unknown} (rendering color=${use_color})"
  print ""

  print -P "$(c_bold 7 '2. ANSI-16 Palette Swatches (bg #282c34 / fg #abb2bf)')"
  local -i i slot b_slot
  local swatch_std swatch_bright
  for (( i = 1; i <= 8; i++ )); do
    slot=$(( i - 1 ))
    b_slot=$(( slot + 8 ))
    if (( use_color )); then
      swatch_std="%K{${slot}}    %k %F{${slot}}Sample%f"
      swatch_bright="%K{${b_slot}}    %k %F{${b_slot}}Sample%f"
    else
      swatch_std="[${slot}] Sample"
      swatch_bright="[${b_slot}] Sample"
    fi
    print -P -- "$(printf '  %-2s %-7s %-7s ' "$slot" "${std_names[$i]}" "${std_hex[$i]}")${swatch_std}   $(printf '%-2s %-14s %-7s ' "$b_slot" "${bright_names[$i]}" "${bright_hex[$i]}")${swatch_bright}"
  done
  print ""
  if (( use_color )); then
    print -P -- "  Normal vs Bold check (UseBrightBold=false): %F{4}Blue Normal%f / %B%F{4}Blue Bold%f%b  %F{5}Magenta Normal%f / %B%F{5}Magenta Bold%f%b"
  else
    print -r -- "  Normal vs Bold check: (color disabled)"
  fi
  print ""

  print -P "$(c_bold 7 '3. Prompt State Showcase')"
  print -P -- "  Clean dir:       $(c_fg 4 '~/code/one-monokai-terminal') $(c_fg 2 "$arrow")"
  print -P -- "  Git clean:       $(c_fg 4 '~/code/one-monokai-terminal') $(c_fg 5 'main') $(c_fg 2 "$arrow")"
  print -P -- "  Git dirty:       $(c_fg 4 '~/code/one-monokai-terminal') $(c_fg 5 'main') $(c_fg 2 '+')$(c_fg 1 '*') $(c_fg 2 "$arrow")"
  print -P -- "  Error + rebase:  $(c_fg 4 "${ellipsis}/pkg/sub/deep") $(c_fg 5 'feat/theme')$(c_fg 8 '|')$(c_fg 3 'rebase') $(c_fg 1 '*') $(c_fg 1 "$arrow")   $(c_fg 3 '(venv)') $(c_fg 8 '12.4s')"
  print -P -- "  SSH session:     $(c_fg 6 'user@host') $(c_fg 4 '~/code/one-monokai-terminal') $(c_fg 5 'main') $(c_fg 2 "$arrow")"
  print ""

  print -P "$(c_bold 7 '4. Syntax Highlighting & LSCOLORS Sample')"
  print -P -- "  Command:  $(c_fg 2 'git') $(c_fg 2 'commit') $(c_fg 6 '-m') $(c_fg 3 '\"feat: add One Monokai\"') $(c_fg 8 '# comment')"
  print -P -- "  Files:    $(c_bold 4 'src/')  $(c_bold 5 'link@')  $(c_bold 2 'sock=')  $(c_bold 3 'pipe|')  $(c_bold 1 'preview.zsh*')  README.md"

  unfunction c_fg c_bold 2>/dev/null || true
}
