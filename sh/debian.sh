# --- Debian / Ubuntu packaging helpers (Bash + Zsh) ---
# Configure DEBEMAIL, DEBFULLNAME, GBP_KEYID, and optional GBP_BPO_DIST
# in ~/.local.sh (see examples/local.sh.example).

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
