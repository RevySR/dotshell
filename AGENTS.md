# AGENTS.md

## Overview

`dotshell` (`~/.shell`) is a cross-platform shell configuration repository managing Zsh, Bash, and shared shell helpers/aliases.

## Compatibility Matrix (Mandatory)

All changes in this repository **must** satisfy the following OS and shell compatibility matrix:

| OS | Supported Shells | Notes |
| --- | --- | --- |
| **Linux** (Debian, Ubuntu, Gentoo, etc.) | **Zsh** & **Bash** | Both `~/.zshrc` and `~/.bashrc` are symlinked and actively used. |
| **FreeBSD** | **Zsh** & **Bash** | Both `~/.zshrc` and `~/.bashrc` must work cleanly (including base `/bin/sh` for `init.sh`, `/usr/local` tool paths, BSD `ls -G` / `CLICOLOR`, and no hard dependency on `/bin/bash` existing at fixed Linux paths). |
| **macOS (Darwin)** | **Zsh only** | macOS uses Zsh directly (`~/.zshrc`). **Bash compatibility on macOS (e.g., `/bin/bash` 3.2 or `~/.bashrc` setup) is NOT required.** `init.sh` must not create or modify `~/.bashrc` on macOS. |

## Repository Layout & Rules

- `zshrc` — **Zsh-only** entry point (`~/.zshrc -> ~/.shell/zshrc`).
  - Auto-resolves `SHELL_HOME` from its symlink target via `${${(%):-%x}:A:h}`.
  - Loads Zinit, Oh-My-Zsh snippets/plugins, macOS plugins (`omz-macos` via `git sparse-checkout` instead of deprecated GitHub `svn`, plus `brew`), and sources `shrc`.
  - Note: GitHub permanently shut down Subversion (`svn`) support; never use `zinit ice svn` for GitHub multi-file subdirectories—use a blobless partial clone (`cloneopts"--filter=blob:none --no-checkout"`) with `git sparse-checkout set --cone` and `nocompile"!"` instead.
- `bashrc` — **Bash-only** entry point for Linux & FreeBSD (`~/.bashrc -> ~/.shell/bashrc`).
  - Configures prompt, programmable completion (Linux & FreeBSD `bash-completion` paths), history (`HISTSIZE=1000000`, `HISTFILESIZE=1000000` + `_history_sync` `PROMPT_COMMAND`), and sources `shrc`.
- `shrc` & `sh/*.sh` — **Bash + Zsh shared layer**.
  - Every file under `shrc` and `sh/*.sh` is sourced by **both** Zsh (Linux/FreeBSD/macOS) and Bash (Linux/FreeBSD).
  - Do **not** use Zsh-only syntax (`(( $+commands[...] ))`, `${0:h:A}`, `if [[ ... ]] { ... }`, unguarded `setopt`, unguarded `compdef`) directly in `shrc` or `sh/*.sh` without guarding or `eval` shielding so Bash parses and runs cleanly.
  - Do **not** hardcode user home paths (e.g., `/home/...`) or assume GNU-only flags (`readlink -f`, `realpath -e`, `ls --color`, `sed -i`) without portable guards for FreeBSD/macOS.
  - When adding completions for shared functions, register both Zsh (`zcompdef`) and Bash (`complete`) completions where practical.
- `examples/local.sh.example` — Documented template for user/machine-specific settings. Personal identities, signing keys, and machine-specific overrides (e.g., `DEBEMAIL`, `DEBFULLNAME`, `GBP_KEYID`, `OSC_DEFAULT_PROJECT`) **must not** be hardcoded in the repository; they live externally in `~/.local.sh`.
- `init.sh` — **POSIX `/bin/sh`** installer so fresh Linux/FreeBSD/macOS systems can link configs before installing extra shells.

## Verification & Git Conventions

- Before committing, syntax-check modified scripts with `sh -n`, `bash -n`, and `zsh -n`, and verify interactive loading in both `zsh` and `bash`.
- **Single-responsibility atomic commits (mandatory)**:
  - Each commit **must** do one and only one logical change with a clear, unambiguous responsibility (`type(scope): summary`, e.g., `feat(ssh): ...`, `fix(zshrc): ...`, `perf(zshrc): ...`, `refactor: ...`, `chore: ...`, `docs: ...`).
  - Never mix structural refactoring with behavior/feature changes, never bundle unrelated modules (`ssh`, `cross`, `packaging`, `bash`, `zsh`) into one commit, and avoid back-and-forth fixup churn across a series.
  - Every commit in a series must stand on its own and pass syntax/load checks independently (`git bisect`-safe).
- Hard-wrap commit messages: keep the subject line concise (<= 72 characters) and wrap all commit body lines at 72-80 columns (strictly never exceeding 80/100 columns).
- Include a `Signed-off-by:` trailer on commits when requested.
