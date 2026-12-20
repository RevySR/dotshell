# --- FreeBSD helpers (Bash + Zsh) ---
_dotshell_path_prepend "/usr/local/sbin"
_dotshell_path_prepend "/usr/local/bin"
export PATH

export CLICOLOR=1
if [ -n "${BASH_VERSION:-}" ]; then
  alias ls='ls -G'
fi
