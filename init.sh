#!/bin/sh
# Portable installer for dotshell (Linux, macOS, FreeBSD)
set -eu

REPO_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"

# 1. Link ~/.zshrc -> <repo>/zshrc
if [ -f "$HOME/.zshrc" ] && [ ! -L "$HOME/.zshrc" ] && [ ! -e "$HOME/.zshrc.bak" ]; then
  mv "$HOME/.zshrc" "$HOME/.zshrc.bak"
  printf 'Backed up existing ~/.zshrc -> ~/.zshrc.bak\n'
fi
rm -f "$HOME/.zshrc"
ln -s "$REPO_DIR/zshrc" "$HOME/.zshrc"
printf 'Linked %s/.zshrc -> %s/zshrc\n' "$HOME" "$REPO_DIR"

# 2. Link ~/.bashrc -> <repo>/bashrc on Linux & FreeBSD (macOS uses Zsh directly)
if [ "$(uname -s)" != "Darwin" ]; then
  if [ -f "$HOME/.bashrc" ] && [ ! -L "$HOME/.bashrc" ] && [ ! -e "$HOME/.bashrc.bak" ]; then
    mv "$HOME/.bashrc" "$HOME/.bashrc.bak"
    printf 'Backed up existing ~/.bashrc -> ~/.bashrc.bak\n'
  fi
  rm -f "$HOME/.bashrc"
  ln -s "$REPO_DIR/bashrc" "$HOME/.bashrc"
  printf 'Linked %s/.bashrc -> %s/bashrc\n' "$HOME" "$REPO_DIR"
fi
