# tmux helpers shared by Bash and Zsh.
# These helpers reuse the user's current tmux server, including an inherited
# TMUX environment, so agent panes remain visible with normal tmux commands.
tmux_agent() {
  command -v tmux >/dev/null 2>&1 || { echo 'tmux is not installed' >&2; return 127; }
  command tmux "$@"
}
alias tmux-agent=tmux_agent
alias ta=tmux_agent
