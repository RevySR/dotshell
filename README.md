# dotshell

Portable shell and tmux configuration for Linux, FreeBSD, and macOS.

## First use

Run this command once on a new machine:

```sh
DOTSHELL_HOME="${DOTSHELL_HOME:-$HOME/.shell}" && git clone --recurse-submodules https://github.com/revysr/dotshell.git "$DOTSHELL_HOME" && "$DOTSHELL_HOME/init.sh"
```

The clone includes all recursive modules. The installer links the shell entry
points and `~/.tmux.conf`. It replaces existing `~/.zshrc`, `~/.bashrc` on
Linux and FreeBSD, and `~/.tmux.conf` links. It creates `.bak` files when a
regular file would be replaced and no backup exists.

Set `DOTSHELL_HOME` before the command when another install path is needed.

## Managed tools

- `tools/zinit` provides the Zsh plugin manager.
- `tools/b4` provides the kernel patch workflow and recursive modules.
- `tools/pyenv` provides Python version management.
- `tools/tpm` provides tmux plugin management.

## Update an existing installation

Open a new shell or source the current shell configuration, then run:

```sh
update-dotshell
```

This command pulls the repository with fast-forward-only behavior, synchronizes
submodule URLs, and initializes or updates all recursive modules. No manual Git
or submodule commands are required for routine updates.

## tmux

TPM is tracked as `tools/tpm`. TPM installs the remaining tmux plugins under
`~/.tmux/plugins`.

The local tmux prefix is `C-a`. A bare `C-b` passes through SSH to a remote
tmux server using the default prefix. `C-a C-a` forwards `C-a`, and `C-a C-b`
forwards `C-b`.

## Linux sbuild configuration

On Linux, `init.sh` links `sbuild/config.pl` to
`~/.config/sbuild/config.pl`. A regular existing config is preserved as
`~/.config/sbuild/config.pl.bak` before the link is created. FreeBSD and macOS
do not create this link.

## Linux udev rules

Run `install-udev` in Bash or Zsh to install or refresh
`/etc/udev/rules.d/65-dotshell.rules`. The command uses sudo when needed,
reloads udev and waits for matching devices to process a change event.
You can keep the devices connected.

The rules require the `plugdev` and `dialout` groups and `/usr/bin/setfacl`
(from the `acl` package on Debian). See the access policy and device list
in [65-dotshell.rules](udev/65-dotshell.rules).

Check the current shell with `id -nG`. If you just joined `plugdev`, run
`newgrp plugdev` to open a shell with that primary group. Existing tmux
servers keep their original groups, including for new panes.
