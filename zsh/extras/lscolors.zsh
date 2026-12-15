# Shell ecosystem color harmony for One Monokai (macOS BSD ls, GNU ls, Zsh completion).
# Uses ANSI-16 color slots so Terminal.app renders the exact One Monokai palette.

() {
  emulate -L zsh

  if [[ -n "${NO_COLOR:-}" || "${TERM:-}" == "dumb" ]]; then
    return 0
  fi

  export CLICOLOR=1
  export LSCOLORS="ExFxCxDxBxegedabagaced"

  if [[ -z "${LS_COLORS:-}" ]]; then
    export LS_COLORS="di=1;34:ln=1;35:so=1;32:pi=1;33:ex=1;31:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43:or=1;31:mi=1;31"
  fi

  local -a existing_list_colors
  if ! zstyle -a ':completion:*' list-colors existing_list_colors; then
    zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
  fi
}
