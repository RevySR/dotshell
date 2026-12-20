# Shared common options, functions, and aliases (Bash + Zsh)

if [ -n "${ZSH_VERSION:-}" ]; then
  setopt nonomatch
fi

alias adl='aria2c -x16 -c'

update_dotshell() {
  git -C "$SHELL_HOME" pull --ff-only || return 1
  git -C "$SHELL_HOME" submodule sync --recursive || return 1
  git -C "$SHELL_HOME" submodule update --init --recursive
}
alias update-dotshell=update_dotshell

unset_proxy() {
  unset http_proxy https_proxy ftp_proxy all_proxy
  unset HTTP_PROXY HTTPS_PROXY FTP_PROXY ALL_PROXY
  echo "Removed http/https/ftp/all proxy"
}
alias up=unset_proxy

hide_git_info() {
  git config --add oh-my-zsh.hide-dirty 1
  git config --add oh-my-zsh.hide-status 1
}

