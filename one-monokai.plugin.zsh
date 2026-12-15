# Zsh Plugin Standard entrypoint for Antidote, Zinit, Antigen, Zplug, Sheldon, etc.
# Delegates prompt initialization to zsh/functions/prompt_one-monokai_setup.

0="${ZERO:-${${0:#$ZSH_ARGZERO}:-${(%):-%N}}}"
0="${${(M)0:#/*}:-$PWD/$0}"

() {
  emulate -L zsh
  local repo_dir="${1:A:h}"
  local func_dir="${repo_dir}/zsh/functions"

  if [[ -d "$func_dir" && ${fpath[(Ie)$func_dir]} -eq 0 ]]; then
    fpath=("$func_dir" $fpath)
  fi

  if zstyle -T ':prompt:one-monokai:*' lscolors && [[ -r "${repo_dir}/zsh/extras/lscolors.zsh" ]]; then
    source "${repo_dir}/zsh/extras/lscolors.zsh"
  fi

  autoload -Uz prompt_one-monokai_setup
  prompt_one-monokai_setup
} "$0"
