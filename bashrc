# ~/.bashrc is only sourced for interactive non-login shells
# /etc/profile will have already been loaded by bash

[ -f /etc/bashrc ] && source /etc/bashrc
# stuff not to be tracked by git goes here
[ -f ~/.bashrc.priv ] && source ~/.bashrc.priv

__path_prepend() {
  local dir
  for dir in "$@"; do
    [ -d "$dir" ] || continue
    case ":$PATH:" in
      *":$dir:"*) ;;
      *) PATH="$dir${PATH:+:$PATH}" ;;
    esac
  done
}

__path_append() {
  local dir
  for dir in "$@"; do
    [ -d "$dir" ] || continue
    case ":$PATH:" in
      *":$dir:"*) ;;
      *) PATH="${PATH:+$PATH:}$dir" ;;
    esac
  done
}

__common_env() {
  umask 0022
  __path_prepend /usr/local/bin "$HOME/local/bin" "$HOME/.local/bin" "$HOME/bin"
  __path_append /opt/bin
  export PATH
  command -v nvim &>/dev/null && export EDITOR=nvim || export EDITOR=vim
  export LESS='-R'
}
__common_env

__aliases() {
  alias which="type -path"
  alias rm="rm -i"
  alias mv="mv -i"
  alias cp="cp -i"
  alias rl="readlink -f"
  alias grep="grep --color=auto"
  alias ls="ls --color=auto"
  alias vim=nvim
  alias o=xdg-open
  alias dm1='du --max-depth=1 -m'
  alias d.='du -sh .'
  [ -f /usr/share/fzf/shell/key-bindings.bash ] &&
    source /usr/share/fzf/shell/key-bindings.bash
}
__aliases

__hostname_color() {
  local hash
  hash=$(printf "%s" "$HOSTNAME" | cksum | cut -f 1 -d ' ')
  # Map to 256-color range 16..255 (skipping dark/dim 0..15)
  echo $(( (hash % 239) + 16 ))
}

__prompt_command() {
  local ps="${PIPESTATUS[*]}"
  if [ "${#BP_PIPESTATUS[@]}" -gt 0 ]; then
    __prompt_pipestatus="${BP_PIPESTATUS[*]}"
  else
    __prompt_pipestatus="$ps"
  fi
  if [[ "$__prompt_pipestatus" =~ ^0(\ 0)*$ ]]; then
    __prompt_status_color='0;32'
  else
    __prompt_status_color='1;31'
  fi

  if [ "$PWD" != "${__last_dirhist_pwd-}" ]; then
    __last_dirhist_pwd="$PWD"
    local tmp="$HOME/.dirhist.$$.tmp"
    { [ -f "$HOME/.dirhist" ] && cat "$HOME/.dirhist"; readlink -m -- "$PWD"; } |
      sort -u | tail -n 1000 > "$tmp" &&
      mv -f -- "$tmp" "$HOME/.dirhist"
  fi
}

__shell_setup() {
  shopt -s extglob
  shopt -s checkwinsize
  shopt -s histappend
  export HISTCONTROL=ignoreboth
  export HISTIGNORE='ls:jobs:cd:fg'
  export HISTSIZE=-1
  export HISTFILESIZE=80000
  export PROMPT_DIRTRIM=3
  # \[ \] bracketing lets readline calculate prompt width
  PS1='\[\e[1;30m\]\t '
  [ -n "${SSH_CONNECTION-}" ] && PS1+="\[\e[38;5;$(__hostname_color)m\]\h "
  PS1+='\[\e[1;34m\]\w '
  PS1+='\[\e[${__prompt_status_color}m\]${__prompt_pipestatus} '
  # trailing NBSP (^V + 160) for tmux.conf backsearch
  PS1+='\$\[\e[m\] '
  PROMPT_COMMAND="__prompt_command${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
}
__shell_setup

__pretty_less() {
  export LESS_TERMCAP_mb=$'\e[1;31m'
  export LESS_TERMCAP_md=$'\e[1;31m'
  export LESS_TERMCAP_me=$'\e[0m'
  export LESS_TERMCAP_se=$'\e[0m'
  export LESS_TERMCAP_so=$'\e[1;44;33m'
  export LESS_TERMCAP_ue=$'\e[0m'
  export LESS_TERMCAP_us=$'\e[1;32m'
}
__pretty_less

__setup_langs() {
  __path_append "$HOME/go/bin" "$HOME/.cargo/bin" "$HOME/.node-modules/bin"
  export PATH
}
__setup_langs

unset -f __path_prepend __path_append __common_env __aliases \
         __hostname_color __shell_setup __pretty_less __setup_langs

__dotfiles_dir=""
if [ -n "${BASH_SOURCE[0]-}" ]; then
  __dotfiles_dir="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
fi
[ -d "$__dotfiles_dir" ] || __dotfiles_dir="$HOME/Source/dotfiles"
for s in "$__dotfiles_dir"/*.lib.sh; do
  [ -f "$s" ] && source "$s"
done
unset __dotfiles_dir s

# stuff not to be tracked by git goes here
[ -f ~/.bashrc.priv.post ] && source ~/.bashrc.priv.post || true

# wezterm shell integration
[ -f /etc/profile.d/wezterm.sh ] && source /etc/profile.d/wezterm.sh || true
