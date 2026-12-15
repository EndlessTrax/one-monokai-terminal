# Opt-in One Monokai presets for zsh-syntax-highlighting and zsh-autosuggestions.
# Source this file in your .zshrc before or after loading those plugins.
# Uses ANSI-16 indices (fg=1..8) so macOS Terminal.app renders exact One Monokai hues.

() {
  emulate -L zsh

  if [[ -n "${NO_COLOR:-}" || "${TERM:-}" == "dumb" ]]; then
    return 0
  fi

  typeset -gA ZSH_HIGHLIGHT_STYLES
  ZSH_HIGHLIGHT_STYLES+=(
    default                      'none'
    unknown-token                'fg=1,bold'
    reserved-word                'fg=1'
    builtin                      'fg=2'
    function                     'fg=2'
    alias                        'fg=2'
    command                      'fg=2'
    hashed-command               'fg=2'
    global-alias                 'fg=2'
    arg0                         'fg=2'
    precommand                   'fg=2,underline'
    suffix-alias                 'fg=2,underline'
    path                         'fg=6,underline'
    path_prefix                  'fg=6,underline'
    path_pathseparator           'fg=6'
    globbing                     'fg=4'
    single-quoted-argument       'fg=3'
    double-quoted-argument       'fg=3'
    rc-quote                     'fg=3'
    dollar-quoted-argument       'fg=5'
    back-quoted-argument         'fg=5'
    dollar-double-quoted-argument 'fg=5'
    back-double-quoted-argument  'fg=5'
    assign                       'fg=6'
    commandseparator             'fg=6'
    redirection                  'fg=6'
    single-hyphen-option         'fg=6'
    double-hyphen-option         'fg=6'
    comment                      'fg=8'
  )

  typeset -g ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
}
