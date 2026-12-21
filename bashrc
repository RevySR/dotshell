# ~/.shell/bashrc: managed Bash config for Linux & FreeBSD

# If not running interactively, don't do anything
case $- in
  *i*) ;;
    *) return ;;
esac

# Auto-resolve repository directory through ~/.bashrc symlink (Linux & FreeBSD)
_ds_bsrc="${BASH_SOURCE[0]}"
while [ -L "$_ds_bsrc" ]; do
  _ds_bdir="$(cd -P -- "$(dirname -- "$_ds_bsrc")" && pwd -P)"
  _ds_bsrc="$(readlink "$_ds_bsrc")"
  case "$_ds_bsrc" in
    /*) ;;
    *) _ds_bsrc="$_ds_bdir/$_ds_bsrc" ;;
  esac
done
SHELL_HOME="$(cd -P -- "$(dirname -- "$_ds_bsrc")" && pwd -P)"
unset _ds_bsrc _ds_bdir
export SHELL_HOME

# Check window size after each command and update LINES and COLUMNS
shopt -s checkwinsize

# Set variable identifying the Debian chroot if present
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
  debian_chroot="$(cat /etc/debian_chroot)"
fi

# Prompt color detection
color_prompt=
case "$TERM" in
  xterm-color|*-256color|xterm-kitty|xterm-ghostty|alacritty|foot*|wezterm|tmux*)
    color_prompt=yes
    ;;
esac

if [ "$color_prompt" = yes ]; then
  PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
  PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt

# Set xterm window title to user@host:dir
case "$TERM" in
  xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
esac

# Color support for ls (GNU dircolors on Linux; FreeBSD uses CLICOLOR/ls -G in sh/freebsd.sh)
if command -v dircolors >/dev/null 2>&1; then
  if [ -r "$HOME/.dircolors" ]; then
    eval "$(dircolors -b "$HOME/.dircolors")"
  else
    eval "$(dircolors -b)"
  fi
  alias ls='ls --color=auto'
fi

if [ -f "$HOME/.bash_aliases" ]; then
  . "$HOME/.bash_aliases"
fi

# Programmable completion (Linux & FreeBSD paths)
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /usr/local/share/bash-completion/bash_completion.sh ]; then
    . /usr/local/share/bash-completion/bash_completion.sh
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

# Bash 历史记录
HISTSIZE=1000000
HISTFILESIZE=1000000
HISTCONTROL=ignoreboth
HISTIGNORE='ls:ll:la:l:pwd:clear:history:exit'
HISTTIMEFORMAT='%Y-%m-%d %H:%M:%S '

shopt -s histappend
shopt -s cmdhist

# 每次显示提示符前同步多窗口历史记录
_history_sync() {
  builtin history -a
  builtin history -n
}

if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 1) )); then
  _history_sync_registered=false
  for _prompt_hook in "${PROMPT_COMMAND[@]}"; do
    if [[ $_prompt_hook == _history_sync ]]; then
      _history_sync_registered=true
      break
    fi
  done
  if [[ $_history_sync_registered == false ]]; then
    PROMPT_COMMAND=(_history_sync "${PROMPT_COMMAND[@]}")
  fi
  unset _history_sync_registered _prompt_hook
else
  case ";${PROMPT_COMMAND:-};" in
    *";_history_sync;"*) ;;
    *) PROMPT_COMMAND="_history_sync${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;;
  esac
fi

# Load shared Bash + Zsh aliases, helpers, completions, b4, fnm, PATH, and ~/.local.sh
. "$SHELL_HOME/shrc"
