# ---- Options ---- #
dry_run=0
for arg in "$@"; do
  case "$arg" in
    --dry-run)
      dry_run=1
      ;;
    *)
      echo "disk-automount: unknown argument: $arg" >&2
      echo "usage: disk-automount [--dry-run]" >&2
      exit 2
      ;;
  esac
done

# ---- Owner ---- #
# NTFS and exFAT have no Linux owner, the files are given to this user.
mount_user="${MOUNT_USER:-}"
uid="1000"
gid="100"
if [ -n "$mount_user" ]; then
  uid=$(id -u "$mount_user" 2>/dev/null || echo 1000)
  gid=$(id -g "$mount_user" 2>/dev/null || echo 100)
fi

# ---- Names ---- #
# Finds the disk of an fstab line, and the folder of a disk in /mnt.
resolve_fstab_dev() {
  local dev="$1"
  case "$dev" in
    UUID=*) printf '/dev/disk/by-uuid/%s\n' "${dev#UUID=}" ;;
    LABEL=*) printf '/dev/disk/by-label/%s\n' "${dev#LABEL=}" ;;
    PARTUUID=*) printf '/dev/disk/by-partuuid/%s\n' "${dev#PARTUUID=}" ;;
    PARTLABEL=*) printf '/dev/disk/by-partlabel/%s\n' "${dev#PARTLABEL=}" ;;
    *) printf '%s\n' "$dev" ;;
  esac
}

sanitize_name() {
  printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//'
}

choose_target() {
  local fstype="$1"
  local path="$2"
  local label="$3"
  local partlabel="$4"
  local base safe="" pl_low cand existing_dev real_path

  base=$(basename "$path")
  if [ -n "$label" ]; then
    safe=$(sanitize_name "$label")
  fi
  if [ -z "$safe" ] && [ -n "$partlabel" ]; then
    pl_low="${partlabel,,}"
    case "$pl_low" in
      "basic data partition"|"microsoft reserved partition"|"efi system partition"|"primary"|"linux filesystem"|"microsoft basic data")
        ;;
      *)
        safe=$(sanitize_name "$partlabel")
        ;;
    esac
  fi
  [ -n "$safe" ] || safe="${fstype}-${base}"

  cand="/mnt/$safe"
  real_path=$(readlink -f "$path" 2>/dev/null || echo "$path")
  if mountpoint -q "$cand" 2>/dev/null; then
    existing_dev=$(findmnt -n -o SOURCE "$cand" 2>/dev/null || true)
    existing_dev=$(readlink -f "$existing_dev" 2>/dev/null || echo "$existing_dev")
    if [ -n "$existing_dev" ] && [ "$existing_dev" != "$real_path" ]; then
      cand="/mnt/${safe}-${base}"
    fi
  fi
  printf '%s\n' "$cand"
}

# ---- Windows Disks ---- #
# Repairs a disk that was not closed properly, never one in hibernation.
mount_ntfs() {
  local dev="$1"
  local mp="$2"
  local in_fstab="$3"
  local i=0 rc=0 real_dev=""

  if [ "$dry_run" -eq 0 ]; then
    while [ ! -b "$dev" ] && [ "$i" -lt 10 ]; do
      sleep 1
      i=$((i + 1))
    done
  fi
  if [ ! -b "$dev" ]; then
    echo "disk-automount: device $dev not present, skipping $mp"
    return 0
  fi

  real_dev=$(readlink -f "$dev" 2>/dev/null || echo "$dev")
  seen_devs["$real_dev"]=1

  if mountpoint -q "$mp"; then
    if [ "$dry_run" -eq 1 ]; then
      echo "disk-automount: [dry-run] already mounted $mp ($dev)"
    fi
    return 0
  fi

  if [ "$dry_run" -eq 1 ]; then
    echo "disk-automount: [dry-run] would mount NTFS $dev -> $mp (fstab=$in_fstab)"
    return 0
  fi

  mkdir -p "$mp"

  if [ "$in_fstab" -eq 1 ]; then
    if mount "$mp" 2>/dev/null; then
      echo "disk-automount: mounted $mp cleanly"
      return 0
    fi
  else
    if mount -t ntfs3 -o "noatime,uid=$uid,gid=$gid,umask=022,windows_names" "$dev" "$mp" 2>/dev/null; then
      echo "disk-automount: mounted $mp cleanly"
      return 0
    fi
  fi

  ntfs-3g.probe --readwrite "$dev" >/dev/null 2>&1 || rc=$?

  if [ "$rc" -eq 14 ]; then
    # Windows Fast Startup hibernation: never run ntfsfix or mount rw.
    echo "disk-automount: $mp is hibernated; mounting read-only"
    mount -t ntfs3 -o "ro,noatime,uid=$uid,gid=$gid,umask=022,windows_names" "$dev" "$mp" || true
    return 0
  fi

  if [ "$rc" -eq 0 ] || [ "$rc" -eq 13 ] || [ "$rc" -eq 15 ]; then
    echo "disk-automount: $mp is dirty (probe rc=$rc); running ntfsfix -d"
    ntfsfix -d "$dev" || true
    if [ "$in_fstab" -eq 1 ]; then
      if mount "$mp"; then
        echo "disk-automount: repaired and mounted $mp"
        return 0
      fi
    else
      if mount -t ntfs3 -o "noatime,uid=$uid,gid=$gid,umask=022,windows_names" "$dev" "$mp"; then
        echo "disk-automount: repaired and mounted $mp"
        return 0
      fi
    fi
  fi

  echo "disk-automount: rw mount failed for $mp (probe rc=$rc); falling back to read-only"
  mount -t ntfs3 -o "ro,noatime,uid=$uid,gid=$gid,umask=022,windows_names" "$dev" "$mp" || true
}

# ---- Other Disks ---- #
mount_generic() {
  local dev="$1"
  local mp="$2"
  local fstype="$3"
  local opts="noatime"

  if [ "$fstype" = "exfat" ] || [ "$fstype" = "vfat" ]; then
    opts="noatime,uid=$uid,gid=$gid,umask=022"
  fi

  if mountpoint -q "$mp"; then
    return 0
  fi

  if [ "$dry_run" -eq 1 ]; then
    echo "disk-automount: [dry-run] would mount $fstype $dev -> $mp ($opts)"
    return 0
  fi

  mkdir -p "$mp"
  if mount -t "$fstype" -o "$opts" "$dev" "$mp"; then
    echo "disk-automount: mounted $mp ($fstype)"
  else
    echo "disk-automount: warning: failed to mount $dev ($fstype) at $mp"
  fi
}

# ---- Start ---- #
if [ "$dry_run" -eq 0 ]; then
  udevadm settle --timeout=5 || true
fi

declare -A seen_devs=()

# ---- Disks In fstab ---- #
# All of them are skipped by the next part, only NTFS ones are mounted here.
if [ -r /etc/fstab ]; then
  while IFS=$'\x1f' read -r raw_dev mp fs; do
    [ -n "$raw_dev" ] && [ -n "$mp" ] || continue
    dev=$(resolve_fstab_dev "$raw_dev")
    real_dev=$(readlink -f "$dev" 2>/dev/null || echo "$dev")
    seen_devs["$real_dev"]=1

    if [ "$fs" = "ntfs3" ] || [ "$fs" = "ntfs" ]; then
      mount_ntfs "$dev" "$mp" 1
    fi
  done < <(awk '!/^[[:space:]]*#/ && NF >= 3 { print $1 "\x1f" $2 "\x1f" $3 }' /etc/fstab)
fi

# ---- Other Internal Disks ---- #
# 2 GB or more, without USB drives and system partitions.
min_bytes=2147483648
while IFS=$'\x1f' read -r path fstype parttype partlabel size label mounted_flag; do
  [ -n "$path" ] || continue
  [ "$mounted_flag" != "1" ] || continue

  real_dev=$(readlink -f "$path" 2>/dev/null || echo "$path")
  if [ -n "${seen_devs[$real_dev]+x}" ]; then
    continue
  fi

  if ! [[ "$size" =~ ^[0-9]+$ ]] || [ "$size" -lt "$min_bytes" ]; then
    continue
  fi

  pt_low="${parttype,,}"
  case "$pt_low" in
    de94bba4-06d1-4d40-a16a-bfd50179d6ac|\
    c12a7328-f81f-11d2-ba4b-00a0c93ec93b|\
    e3c9e316-0b5c-4db8-817d-f92df00215ae|\
    0657fd6d-a4ab-43c4-84e5-0933c84b4f4f|\
    bc13c2ff-59e6-4262-a352-b275fd6f7172|\
    21686148-6449-6e6f-744e-656564454649)
      continue
      ;;
  esac

  label_low="${label,,}"
  case "$label_low" in
    recovery|"system reserved"|winre|efi|esp|boot)
      continue
      ;;
  esac

  if [ -z "$fstype" ]; then
    fstype=$(blkid -o value -s TYPE "$path" 2>/dev/null || true)
  fi
  case "$fstype" in
    ntfs|ext4|xfs|btrfs|exfat|vfat)
      ;;
    *)
      continue
      ;;
  esac

  seen_devs["$real_dev"]=1
  target=$(choose_target "$fstype" "$path" "$label" "$partlabel")

  if [ "$fstype" = "ntfs" ]; then
    mount_ntfs "$path" "$target" 0
  else
    mount_generic "$path" "$target" "$fstype"
  fi
done < <(
  lsblk -b -J -o NAME,PATH,FSTYPE,PARTTYPE,PARTLABEL,SIZE,LABEL,MOUNTPOINT,MOUNTPOINTS,RM,TRAN \
    | jq -r '
        def clean: (. // "") | tostring | gsub("[\u001f\n\r]"; " ");
        .blockdevices[]
        | select(
            ((.rm | tostring) != "true")
            and ((.rm | tostring) != "1")
            and ((.tran // "") != "usb")
            and (((.name // "") | test("^(zram|loop|sr|fd)")) | not)
          )
        | if ((.children // []) | length) > 0 then
            (.children[] | recurse(.children[]?) | select(((.children // []) | length) == 0))
          else
            .
          end
        | [
            ((.path // ("/dev/" + .name)) | clean),
            (.fstype | clean),
            (.parttype | clean),
            (.partlabel | clean),
            ((.size // 0) | tostring),
            (.label | clean),
            (if ((.mountpoint // "") != "") or (((.mountpoints // []) | map(select(. != null and . != "")) | length) > 0) then "1" else "0" end)
          ]
        | join("\u001f")
      '
)
