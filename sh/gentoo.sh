# --- Gentoo helpers (Bash + Zsh) ---
gen_update_index() {
  sudo eix-sync -a
}
alias gen-update-index=gen_update_index
alias gui=gen_update_index

gen_update() {
  sudo emerge -avuD --keep-going @world
}
alias gen-update=gen_update
alias gu=gen_update

gen_rebuild() {
  sudo emerge -avej --update --keep-going @world
}
alias gen-rebuild=gen_rebuild
alias gr=gen_rebuild

gen_kernel_update() {
  local kernel_index
  kernel_index="$(eselect kernel list | grep linux | tail -n 1 | awk '{print $1}' | tr '[]' '  ' | awk '{print $1}')"
  sudo eselect kernel set "$kernel_index"
  sudo genkernel all --kernel-config=/root/newconfig
}
alias gen-kernel-update=gen_kernel_update
alias gku=gen_kernel_update
