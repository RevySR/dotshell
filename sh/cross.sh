# --- Cross-compile env switcher (Bash + Zsh) ---
# Usage: cxenv <riscv|loong|arm64>    clear: cxenv-unset
cxenv() {
  local rustc_ver
  case "${1:-}" in
    riscv)
      export DEB_BUILD_PROFILES=pkg.linux-upstream.nokernelheaders
      export ARCH=riscv
      export CROSS_COMPILE=riscv64-linux-gnu-
      export RUST_TARGET=riscv64gc-unknown-linux-gnu
      ;;
    loong|loong64|loongarch)
      export DEB_BUILD_PROFILES=pkg.linux-upstream.nokernelheaders
      export ARCH=loongarch
      export CROSS_COMPILE=loongarch64-linux-gnu-
      export RUST_TARGET=loongarch64-unknown-linux-gnu
      ;;
    arm64|aarch64)
      export DEB_BUILD_PROFILES=pkg.linux-upstream.nokernelheaders
      export ARCH=arm64
      export CROSS_COMPILE=aarch64-linux-gnu-
      export RUST_TARGET=aarch64-unknown-linux-gnu
      ;;
    *)
      echo "Usage: cxenv <riscv|loong|arm64>    clear: cxenv-unset"
      return 1
      ;;
  esac

  if command -v rustc >/dev/null 2>&1; then
    rustc_ver="$(rustc --version)"
    rustc_ver="${rustc_ver#rustc }"
    rustc_ver="${rustc_ver%% *}"
    export RUST_LIB_SRC="/usr/src/rustc-${rustc_ver}/library"
  else
    unset RUST_LIB_SRC
  fi

  echo "ARCH=$ARCH  CROSS_COMPILE=$CROSS_COMPILE  RUST_TARGET=$RUST_TARGET"
  echo "DEB_BUILD_PROFILES=$DEB_BUILD_PROFILES  RUST_LIB_SRC=${RUST_LIB_SRC:-unset}"
  command -v "${CROSS_COMPILE}gcc" >/dev/null 2>&1 || \
    echo "!! Missing ${CROSS_COMPILE}gcc, install: sudo apt install gcc-${CROSS_COMPILE%-}"
  command -v rustc >/dev/null 2>&1 || \
    echo "!! Missing rustc/rust-src, install: sudo apt install rustc rust-src"
}

cxenv_unset() {
  unset DEB_BUILD_PROFILES ARCH CROSS_COMPILE RUST_TARGET RUST_LIB_SRC
  echo "Cross-compile environment variables cleared"
}

if [ -n "${ZSH_VERSION:-}" ]; then
  eval '_cxenv() {
    local -a targets
    targets=("riscv:RISC-V 64 (riscv64-linux-gnu)" \
      "loong:LoongArch 64 (loongarch64-linux-gnu)" \
      "arm64:ARM64 (aarch64-linux-gnu)")
    _describe -t targets "target architecture" targets
  }
  zcompdef _cxenv cxenv'
elif [ -n "${BASH_VERSION:-}" ]; then
  complete -W "riscv loong arm64" cxenv
fi

alias cxenv-unset=cxenv_unset
