# --- Debian packaging helpers (Bash + Zsh, loaded across distros) ---
# Configure DEBEMAIL, DEBFULLNAME, GBP_KEYID, optional GBP_BPO_DIST,
# and optional DOTSHELL_NO_MOTD=1 in ~/.local.sh (see examples/local.sh.example).

# Return space-separated missing Debian packaging package names.
# Scope: "required" (needed by gbp_sbuild), "recommended", or "all" (default).
_deb_missing_pkgs() {
  local scope="${1:-all}"
  local missing=""
  if [ "$scope" = "all" ] || [ "$scope" = "required" ]; then
    command -v sbuild >/dev/null 2>&1            || missing="${missing:+$missing }sbuild"
    command -v gbp >/dev/null 2>&1               || missing="${missing:+$missing }git-buildpackage"
    command -v debsign >/dev/null 2>&1           || missing="${missing:+$missing }devscripts"
    command -v dpkg-buildpackage >/dev/null 2>&1 || missing="${missing:+$missing }dpkg-dev"
    command -v autopkgtest >/dev/null 2>&1       || missing="${missing:+$missing }autopkgtest"
  fi
  if [ "$scope" = "all" ] || [ "$scope" = "recommended" ]; then
    command -v lintian >/dev/null 2>&1           || missing="${missing:+$missing }lintian"
    command -v dput >/dev/null 2>&1              || missing="${missing:+$missing }dput"
  fi
  printf '%s' "$missing"
}

# Manual check for Debian packaging toolchain status on Debian-like hosts
debcheck() {
  local entry cmd pkg bin_path missing
  for entry in \
    "sbuild:sbuild" \
    "gbp:git-buildpackage" \
    "debsign:devscripts" \
    "dpkg-buildpackage:dpkg-dev" \
    "autopkgtest:autopkgtest" \
    "lintian:lintian" \
    "dput:dput"
  do
    cmd="${entry%%:*}"
    pkg="${entry#*:}"
    if bin_path="$(command -v "$cmd" 2>/dev/null)"; then
      printf '  [ok]      %-18s (%s)\n' "$pkg" "$bin_path"
    else
      printf '  [missing] %-18s (command: %s)\n' "$pkg" "$cmd"
    fi
  done
  missing="$(_deb_missing_pkgs all)"
  if [ -n "$missing" ]; then
    printf 'Install missing packages: sudo apt install %s\n' "$missing"
    return 1
  fi
  return 0
}

# Login-shell MOTD hint (only on Debian-like hosts outside tmux)
_dotshell_deb_motd() {
  [ "${_DOTSHELL_DEBIAN_LIKE:-0}" = "1" ] || return 0
  case "$-" in
    *i*) ;;
    *) return 0 ;;
  esac
  [ -z "${TMUX:-}" ] || return 0
  [ "${DOTSHELL_NO_MOTD:-0}" != "1" ] || return 0
  [ -z "${DOTSHELL_MOTD_SHOWN:-}" ] || return 0
  if [ -n "${ZSH_VERSION:-}" ]; then
    case "$-" in
      *l*) ;;
      *) return 0 ;;
    esac
  elif [ -n "${BASH_VERSION:-}" ]; then
    shopt -q login_shell || return 0
  else
    return 0
  fi

  export DOTSHELL_MOTD_SHOWN=1
  local missing
  missing="$(_deb_missing_pkgs all)"
  if [ -n "$missing" ]; then
    printf '[motd] Missing Debian dev packages: %s -> sudo apt install %s\n' \
      "$missing" "$missing" >&2
  fi
}

# By default the upload is _source.changes (source only, needed for testing
# migration).  Pass --to-new as the first argument for uploads to NEW (new
# packages, the first upload of a package to backports), which reject
# source-only: sbuild then also builds the source and writes a single
# source + binaries _<arch>.changes instead.  Only one changes file is made
# per build, because sbuild signing a second one re-signs the shared
# .buildinfo and leaves the first one with a stale checksum (#977674).
# --debbuildopt=-sa always includes the orig tarball, so a -2 upload works
# while the package is still in NEW or not yet in the archive.
gbp_sbuild() {
  if [ $# -eq 0 ]; then
    echo "Usage: gbp_sbuild <dist> [--to-new] [gbp-args...]" >&2
    return 1
  fi
  if [ "${_DOTSHELL_DEBIAN_LIKE:-0}" = "1" ]; then
    local missing_req missing_rec
    missing_req="$(_deb_missing_pkgs required)"
    if [ -n "$missing_req" ]; then
      printf 'gbp_sbuild: missing required packages: %s\n' "$missing_req" >&2
      printf 'Install: sudo apt install %s\n' "$missing_req" >&2
      return 1
    fi
    missing_rec="$(_deb_missing_pkgs recommended)"
    if [ -n "$missing_rec" ]; then
      printf 'gbp_sbuild: note: missing recommended packages: %s (sudo apt install %s)\n' \
        "$missing_rec" "$missing_rec" >&2
    fi
  fi

  local dist="$1"
  shift
  local changes_opt=--source-only-changes
  if [ "${1:-}" = "--to-new" ]; then
    changes_opt=--source
    shift
  fi
  if [ -n "${GBP_KEYID:-}" ]; then
    set -- --keyid="$GBP_KEYID" "$@"
  fi
  gbp buildpackage \
    --git-builder="sbuild -d $dist --no-clean-source --run-autopkgtest" \
    "$changes_opt" \
    --debbuildopt=-sa \
    "$@"
}

bunstable() { gbp_sbuild unstable "$@"; }
bbpo()      { gbp_sbuild "${GBP_BPO_DIST:-trixie-backports}" "$@"; }
bexp()      { gbp_sbuild experimental "$@"; }

alias bunstablenew='bunstable --git-ignore-new'
alias bexpnew='bexp --git-ignore-new'
