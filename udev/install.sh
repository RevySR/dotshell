#!/bin/sh
# Install a root-owned copy only on explicit request.
set -eu

if [ "$(uname -s)" != Linux ]; then
  echo 'install-udev requires Linux.' >&2
  exit 1
fi

rules_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
rules="$rules_dir/65-dotshell.rules"
dest="/etc/udev/rules.d/${rules##*/}"

for tool in udevadm awk; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'install-udev requires %s.\n' "$tool" >&2
    exit 1
  fi
done
for group in plugdev dialout; do
  if ! getent group "$group" >/dev/null; then
    printf 'Missing group %s. No rules were installed.\n' "$group" >&2
    exit 1
  fi
done
if [ ! -x /usr/bin/setfacl ]; then
  echo 'Missing /usr/bin/setfacl. Install the acl package and retry.' >&2
  exit 1
fi
if [ ! -s "$rules" ] || [ ! -r "$rules" ]; then
  printf 'Missing or unreadable rules file: %s\n' "$rules" >&2
  exit 1
fi
if [ -e "$dest" ] || [ -L "$dest" ]; then
  if [ -L "$dest" ] || [ ! -f "$dest" ] || ! grep -q '^# Managed by dotshell\.' "$dest"; then
    printf 'Refusing to replace unmanaged file: %s\n' "$dest" >&2
    exit 1
  fi
fi

# Older udev versions have no verify subcommand.
if udevadm verify --help >/dev/null 2>&1; then
  udevadm verify "$rules"
fi

udev_as_root() {
  if [ "$(id -u)" = 0 ]; then
    "$@"
  else
    sudo "$@"
  fi
}

# Read the ID alternatives in the access rules so there is only one device list.
# ATTR matches the USB node. ATTRS matches its serial, HID or video children.
usb_targets() {
  awk -F '"' -v vid="$1" -v pid="$2" '
    function has_id(key, id, i) {
      for (i = 1; i < NF; i += 2)
        if ($i ~ key) return index("|" $(i+1) "|", "|" id "|")
      return 0
    }
    /^[[:space:]]*#/ { next }
    { gsub(/[[:space:]]/, "") }
    /^LABEL=/ { section = $2 }
    /GOTO="dotshell_(uaccess|serial)"/ {
      if (!has_id("idVendor|ID_VENDOR_ID", vid) ||
          !has_id("idProduct|ID_MODEL_ID", pid)) next
      if ($1 == "SUBSYSTEM==") print $2
      else if ($1 == "ATTR{idVendor}==") print "usb"
      else if ($1 == "KERNEL==" && $2 == "ttyACM[0-9]*") print "acm"
      else if (section == "dotshell_tty") print "tty"
      else if (section == "dotshell_video") print "video4linux"
    }
  ' "$rules"
}

# A USB path alone would trigger every child, including unrelated interfaces.
refresh_usb() {
  usb=$1
  read -r vid < "$usb/idVendor" || return 0
  read -r pid < "$usb/idProduct" || return 0
  targets=$(usb_targets "$vid" "$pid")
  for target in $targets; do
    case "$target" in
      usb) set -- --subsystem-match=usb --sysname-match="${usb##*/}" ;;
      acm) set -- --subsystem-match=tty --sysname-match='ttyACM[0-9]*' ;;
      tty) set -- --subsystem-match=tty --sysname-match='ttyACM[0-9]*' --sysname-match='ttyUSB[0-9]*' ;;
      block) set -- --subsystem-match=block --property-match=ID_BUS=usb ;;
      hidraw|video4linux) set -- --subsystem-match="$target" ;;
      *) continue ;;
    esac
    udev_as_root udevadm trigger --action=change --settle --verbose \
      --parent-match="$usb" "$@" || {
      printf 'Failed to refresh %s:%s (%s). Reconnect the device.\n' "$vid" "$pid" "$target" >&2
      refresh_failed=1
    }
  done
}

udev_as_root install -D -T -C -o root -g root -m 0644 -- "$rules" "$dest"
udev_as_root udevadm control --reload
printf 'Installed %s and reloaded udev.\n' "$dest"

# Finish the other devices if one disappears during the refresh.
refresh_failed=0
for usb in /sys/bus/usb/devices/[0-9]*-*; do
  [ -r "$usb/idVendor" ] && [ -r "$usb/idProduct" ] || continue
  refresh_usb "$usb"
done
exit "$refresh_failed"
