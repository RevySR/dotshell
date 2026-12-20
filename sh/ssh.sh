# --- SSH helpers (Bash + Zsh, Linux / macOS / FreeBSD) ---
unalias cssh cscp csftp 2>/dev/null || true

# Fallback to 1Password SSH agent socket if SSH_AUTH_SOCK is unset or stale
# Checks both ~/.1password/agent.sock (Linux & macOS symlink) and macOS Group Container path
_dotshell_init_1p_sock() {
  local sock
  if [ -z "${SSH_AUTH_SOCK:-}" ] || [ ! -S "$SSH_AUTH_SOCK" ]; then
    for sock in \
      "$HOME/.1password/agent.sock" \
      "$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
    do
      if [ -S "$sock" ]; then
        export SSH_AUTH_SOCK="$sock"
        return 0
      fi
    done
  fi
}
_dotshell_init_1p_sock

cssh()  { ssh  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 "$@"; }
cscp()  { scp  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 "$@"; }
csftp() { sftp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 "$@"; }

if [ -n "${ZSH_VERSION:-}" ]; then
  zcompdef cssh=ssh cscp=scp csftp=sftp
elif [ -n "${BASH_VERSION:-}" ]; then
  declare -F _ssh >/dev/null 2>&1 && complete -F _ssh cssh csftp
  declare -F _scp >/dev/null 2>&1 && complete -F _scp cscp
fi

# --- tmux SSH_AUTH_SOCK refresh ---
# Run inside an old tmux pane after re-attaching to pick up the current agent
# (tmux's update-environment syncs SSH_AUTH_SOCK into the session env on attach).
agent_refresh() {
  if [ -z "${TMUX:-}" ]; then
    echo "Not inside a tmux session" >&2
    return 1
  fi
  local line sock
  line="$(tmux show-environment SSH_AUTH_SOCK 2>/dev/null)"
  case "$line" in
    SSH_AUTH_SOCK=*)
      sock="${line#SSH_AUTH_SOCK=}"
      if [ -n "$sock" ] && [ -S "$sock" ]; then
        export SSH_AUTH_SOCK="$sock"
        echo "Updated SSH_AUTH_SOCK: $SSH_AUTH_SOCK"
        return 0
      fi
      ;;
  esac
  echo "No valid SSH_AUTH_SOCK in session environment" >&2
  return 1
}

alias agent-refresh=agent_refresh
