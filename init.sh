#!/bin/sh
# Portable installer for dotshell (Linux, macOS, FreeBSD)
set -eu

REPO_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"

# 1. Link ~/.zshrc -> <repo>/zshrc
if [ -f "$HOME/.zshrc" ] && [ ! -L "$HOME/.zshrc" ] && [ ! -e "$HOME/.zshrc.bak" ]; then
  mv "$HOME/.zshrc" "$HOME/.zshrc.bak"
  printf 'Backed up existing ~/.zshrc -> ~/.zshrc.bak\n'
fi

# 2. Link tmux configuration when tmux support is present.
if [ -f "$REPO_DIR/tmux/tmux.conf" ]; then
  if [ -f "$HOME/.tmux.conf" ] && [ ! -L "$HOME/.tmux.conf" ] && [ ! -e "$HOME/.tmux.conf.bak" ]; then
    mv "$HOME/.tmux.conf" "$HOME/.tmux.conf.bak"
    printf 'Backed up existing ~/.tmux.conf -> ~/.tmux.conf.bak\n'
  fi
  rm -f "$HOME/.tmux.conf"
  ln -s "$REPO_DIR/tmux/tmux.conf" "$HOME/.tmux.conf"
  printf 'Linked %s/.tmux.conf -> %s/tmux/tmux.conf\n' "$HOME" "$REPO_DIR"
fi
rm -f "$HOME/.zshrc"
ln -s "$REPO_DIR/zshrc" "$HOME/.zshrc"
printf 'Linked %s/.zshrc -> %s/zshrc\n' "$HOME" "$REPO_DIR"

# 3. Link ~/.bashrc -> <repo>/bashrc on Linux & FreeBSD (macOS uses Zsh directly)
if [ "$(uname -s)" != "Darwin" ]; then
  if [ -f "$HOME/.bashrc" ] && [ ! -L "$HOME/.bashrc" ] && [ ! -e "$HOME/.bashrc.bak" ]; then
    mv "$HOME/.bashrc" "$HOME/.bashrc.bak"
    printf 'Backed up existing ~/.bashrc -> ~/.bashrc.bak\n'
  fi
  rm -f "$HOME/.bashrc"
  ln -s "$REPO_DIR/bashrc" "$HOME/.bashrc"
  printf 'Linked %s/.bashrc -> %s/bashrc\n' "$HOME" "$REPO_DIR"
fi
