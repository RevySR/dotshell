# dotshell zshrc - auto-resolves symlink target on Linux, macOS, and FreeBSD
export SHELL_HOME=${${(%):-%x}:A:h}
export MY_ZSH=$SHELL_HOME
typeset -U path PATH

#zmodload zsh/zprof
source "$SHELL_HOME/tools/zinit/zinit.zsh"

# macOS Homebrew (avoid re-forking `brew shellenv` in subshells/tmux panes)
if [[ $OSTYPE == darwin* ]]; then
  if [[ -n "${HOMEBREW_PREFIX:-}" && -d "$HOMEBREW_PREFIX/bin" ]]; then
    path=("$HOMEBREW_PREFIX/bin" "$HOMEBREW_PREFIX/sbin" $path)
    [[ -d "$HOMEBREW_PREFIX/share/zsh/site-functions" ]] && \
      fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" $fpath)
  elif [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
fi

# Theme & prompt prerequisites (synchronous so first prompt renders cleanly)
ZSH_THEME="ys"
zinit snippet OMZL::async_prompt.zsh
zinit snippet OMZL::git.zsh
zinit snippet OMZL::completion.zsh
zinit snippet OMZL::history.zsh
HISTSIZE=1000000
SAVEHIST=1000000
zinit snippet OMZL::theme-and-appearance.zsh
# Stub svn_prompt_info required by ys.zsh-theme without spawning `svn info`
(( $+functions[svn_prompt_info] )) || svn_prompt_info() {}
zinit snippet OMZT::ys.zsh-theme

# ssh agent (synchronous so SSH_AUTH_SOCK is ready immediately; prefer 1Password)
if [[ -z "${SSH_AUTH_SOCK:-}" || ! -S "$SSH_AUTH_SOCK" ]]; then
  for _1p_sock in \
    "$HOME/.1password/agent.sock" \
    "$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
  do
    if [[ -S "$_1p_sock" ]]; then
      export SSH_AUTH_SOCK="$_1p_sock"
      break
    fi
  done
  unset _1p_sock
fi
zstyle :omz:plugins:ssh-agent agent-forwarding yes
zinit snippet OMZP::ssh-agent/ssh-agent.plugin.zsh

# pyenv: expose shims on PATH synchronously (~0 ms); defer shell wrapper to turbo
_dotshell_has_pyenv=0
if (( $+commands[bash] )) && [[ -x "$SHELL_HOME/tools/pyenv/bin/pyenv" ]]; then
  export PYENV_ROOT="$HOME/.pyenv"
  path=("$PYENV_ROOT/shims" "$SHELL_HOME/tools/pyenv/bin" $path)
  _dotshell_has_pyenv=1
fi

# tmux: only load synchronously when autostart is explicitly enabled
if [[ "${ZSH_TMUX_AUTOSTART:-false}" == "true" ]]; then
  zinit snippet OMZP::tmux/tmux.plugin.zsh
fi

# Shared Bash + Zsh aliases, helpers, completions (zcompdef), and PATH/tools
source "$SHELL_HOME/shrc"

# --- Zinit Turbo (async post-prompt) ---
# Load completions, keybindings, and heavy plugin wrappers before zicompinit/zicdreplay
zinit wait lucid for \
    zdharma-continuum/history-search-multi-word \
    OMZP::sudo/sudo.plugin.zsh \
  if'[[ "${ZSH_TMUX_AUTOSTART:-false}" != "true" ]]' \
    OMZP::tmux/tmux.plugin.zsh \
  if'(( _dotshell_has_pyenv ))' \
    OMZP::pyenv/pyenv.plugin.zsh \
  if'[[ $OSTYPE == darwin* ]]' \
    depth"1" \
    nocompile"!" \
    cloneopts"--filter=blob:none --no-checkout" \
    atclone"git sparse-checkout set --cone plugins/macos && git checkout -q" \
    pick"plugins/macos/macos.plugin.zsh" \
    id-as"omz-macos" \
    ohmyzsh/ohmyzsh \
  if'[[ $OSTYPE == darwin* ]] && (( $+commands[brew] ))' \
    OMZP::brew/brew.plugin.zsh \
  blockf \
    zsh-users/zsh-completions \
  atload"!_zsh_autosuggest_start" \
    zsh-users/zsh-autosuggestions \
  atinit"ZINIT[COMPINIT_OPTS]=-C; zicompinit; zicdreplay; unset _dotshell_has_pyenv" \
    zdharma-continuum/fast-syntax-highlighting

# Force locale
export LANG=en_US.UTF-8
export LC_CTYPE="en_US.UTF-8"
