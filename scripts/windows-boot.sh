# ---- Settings ---- #
esp="${1:-/boot}"
locale="${2:-en_US}"
locale="${locale%%.*}"
locale="${locale//_/-}"
loader="$esp/EFI/Microsoft"
menu='\EFI\Menu\menu.efi'
bootmgr='{9dea862c-5cdd-4e70-acc1-f32b344d4795}'

existed=0
if [ -e "$loader" ]; then
  existed=1
fi

# ---- Installation ---- #
# There, only the USB drive's system knows which format each disk has. lsblk and bcd-sys need it.
[ -e /run/udev ] || ln -s /proc/1/root/run/udev /run/udev || true

# ---- Files ---- #
# The boot partition is only written when something changed.
replace_file() {
  if ! cmp -s "$1" "$2"; then
    mkdir -p "${2%/*}"
    cp "$1" "$2.new"
    sync "$2.new"
    mv "$2.new" "$2"
  fi
}

cleanup() {
  if [ "$mounted" -eq 1 ]; then
    umount "$work/windows" || true
  fi
  rm -rf --one-file-system "$work"
}

# ---- Menu ---- #
# Windows gets its own line, and always comes back to this menu.
direct_entry() {
  printf 'title Windows\nefi /EFI/Microsoft/Boot/bootmgfw.efi\nsort-key o_windows\n' >"$work/windows.conf"
  replace_file "$work/windows.conf" "$esp/loader/entries/windows.conf"
  if ! grep -qx 'auto-entries no' "$esp/loader/loader.conf"; then
    { cat "$esp/loader/loader.conf"; echo 'auto-entries no'; } >"$work/loader.conf"
    replace_file "$work/loader.conf" "$esp/loader/loader.conf"
  fi
}

return_to_menu() {
  local current uuid id
  replace_file "$esp/EFI/systemd/systemd-bootx64.efi" "$esp/EFI/Menu/menu.efi"

  current=$(printf 'cd Objects\\%s\\Elements\\12000002\nlsval Element\nq\n' "$bootmgr" | hivexsh "$loader/Boot/BCD")
  if [ "$current" != "$menu" ]; then
    cp "$loader/Boot/BCD" "$work/BCD"
    cat >"$work/menu.reg" <<EOF
[\\Objects\\$bootmgr\\Elements\\12000002]
"Element"="${menu//\\/\\\\}"

[\\Objects\\$bootmgr\\Description]
"FirmwareVariable"=-

EOF
    hivexregedit --merge "$work/BCD" "$work/menu.reg"
    replace_file "$work/BCD" "$loader/Boot/BCD"
    echo "windows-boot: Windows now returns to the systemd-boot menu"
  fi

  if [ -d /sys/firmware/efi/efivars ]; then
    uuid=$(lsblk -ndo PARTUUID "$(findmnt -nro SOURCE -t vfat --mountpoint "$esp")")
    "$EFIBOOTMGR" -v >"$work/entries"
    while read -r id; do
      "$EFIBOOTMGR" -q -b "$id" -B
      echo "windows-boot: removed firmware entry $id"
    done < <(sed -nE "/GPT,$uuid,.*bootmgfw\.efi/I { /57494e444f5753|\[Next\]/I s/^Boot([0-9A-F]{4}).*/\1/p }" "$work/entries")
  fi
}

configure_menu() {
  if [ -f "$esp/EFI/systemd/systemd-bootx64.efi" ] && [ -f "$esp/loader/loader.conf" ]; then
    direct_entry
    return_to_menu
  fi
}

# ---- Windows ---- #
# Creates the boot files of a Windows found on a disk.
windows_name() {
  local build
  build=$(printf 'cd Microsoft\\Windows NT\\CurrentVersion\nlsval CurrentBuild\nq\n' \
    | hivexsh "$1/Windows/System32/config/SOFTWARE" 2>/dev/null) || build=0
  if [[ "$build" =~ ^[0-9]+$ ]] && [ "$build" -ge 22000 ]; then
    echo "Windows 11"
  elif [[ "$build" =~ ^[0-9]+$ ]] && [ "$build" -ge 10240 ]; then
    echo "Windows 10"
  else
    echo "Windows"
  fi
}

add_windows() {
  local root="$1" name
  shift
  name=$(windows_name "$root")
  if bcd-sys "$root" --firmware uefi --syspath "$esp" --locale "$locale" --prodname "$name" "$@" >"$work/log" 2>&1 \
    && [ -s "$loader/Boot/BCD" ] \
    && cmp -s "$root/Windows/Boot/EFI/bootmgfw.efi" "$loader/Boot/bootmgfw.efi"; then
    echo "windows-boot: added $name from $dev"
    return 0
  fi
  echo "windows-boot: could not add $name from $dev" >&2
  cat "$work/log" >&2
  return 1
}

# ---- Existing Boot Files ---- #
# When Windows is already on the boot partition, only the menu is updated.
if [ "$existed" -eq 1 ] && [ ! -f "$loader/Boot/bootmgfw.efi" ]; then
  echo "windows-boot: $loader is incomplete, leaving it untouched" >&2
  exit 1
fi

work=$(mktemp -d)
mounted=0

trap cleanup EXIT

if [ -f "$loader/Boot/BCD" ] && [ -f "$loader/Boot/bootmgfw.efi" ]; then
  configure_menu
  exit 0
fi

# ---- Search ---- #
# Looks for Windows on every internal NTFS disk.
mkdir "$work/windows" "$work/tmp"
export TMPDIR="$work/tmp"

added=0
while read -r dev; do
  root=$(findmnt -nro TARGET -S "$dev" | head -n1 || true)
  if [ -z "$root" ]; then
    mount -t ntfs3 -o ro "$dev" "$work/windows" 2>/dev/null || continue
    mounted=1
    root="$work/windows"
  fi

  if [ -f "$root/Windows/Boot/EFI/bootmgfw.efi" ] && [ -f "$root/Windows/System32/winload.efi" ]; then
    if [ "$added" -eq 0 ]; then
      if add_windows "$root" --clean; then
        added=1
      elif [ "$existed" -eq 0 ]; then
        rm -rf "$loader"
      fi
    else
      add_windows "$root" || true
    fi
  fi

  if [ "$mounted" -eq 1 ]; then
    umount "$work/windows"
    mounted=0
  fi
done < <(lsblk -lnpo PATH,FSTYPE,RM | awk '$2 == "ntfs" && $3 == "0" { print $1 }')

if [ "$added" -eq 1 ]; then
  configure_menu
fi
