# The part of the installer that works on the computer. The window only asks the questions.
#
#   nihility-install detect                     what is in this computer, in JSON
#   nihility-install room <disk>                how much NihilityOS can take beside the system that is there, in JSON
#   nihility-install config <answers> <folder>  writes the configuration in a folder, touches no disk
#   nihility-install plan <answers>             shows what would happen to the disk, changes nothing
#   nihility-install run <answers>              installs. The password comes from the standard input
#   nihility-install resume <id>                goes on with an installation that was cut, "unfinished" in detect. Same password rule
#   nihility-install forget <id>                gives up on it. Its two partitions go away when they were made beside a system
#   nihility-install detect-demo, room-demo, demo   the same for a try of the window: invented disks, nothing written
#
# The disk is one of: "erase" (all of it), "beside" (.size bytes next to the system that is there, which gets
# smaller if it must), "replace" (the place of one system, .system), "manual" (partitions that exist, .parts).
#
# Lines that start with @ are for the window: "@step <name>", "@progress <0-100>", "@error <name>",
# "@waiting network" (empty when it is over), "@size <bytes to download>", "@unfinished <id>" when resume can go on.

# ---- Settings ---- #
template=${NIHILITY_TEMPLATE:?}
target=${NIHILITY_TARGET:-/mnt}
mib=$((1024 * 1024))
gib=$((1024 * mib))
boot_size=4 # GB, for eight versions of the system and the files of Windows
part=/dev/disk/by-partuuid
# Everything is compressed from the first file. modules/system/btrfs.nix keeps the same options.
btrfs_options=compress=zstd:1,noatime

step() { printf '@step %s\n' "$1"; }
info() { printf '%s\n' "$*"; }
# die <name for the window> <text>
die() {
  printf '@error %s\n' "$1"
  printf 'Error: %s\n' "$2" >&2
  exit 1
}

answer() { jq -r "$1 // empty" "$answers"; }

# ---- Detection ---- #
bus_id() {
  local domain bus slot
  IFS=:. read -r domain bus slot _ <<< "$1"
  printf 'PCI:%d@%d:%d:%d' "0x$bus" "0x$domain" "0x$slot" "${1##*.}"
}

detect_hardware() {
  local dev id
  cpu=intel
  grep -q AuthenticAMD /proc/cpuinfo && cpu=amd

  profile=desktop
  case $(cat /sys/class/dmi/id/chassis_type 2> /dev/null) in
    8 | 9 | 10 | 11 | 14 | 30 | 31 | 32) profile=laptop ;;
  esac

  # 0x03 is a graphics card. RTX cards start at 0x1e00, GTX 900 cards at 0x1340.
  amd="" intel="" nvidia="" nvidia_bus="" cards=()
  for dev in /sys/bus/pci/devices/*; do
    [ -e "$dev/class" ] || continue
    [[ $(< "$dev/class") == 0x03* ]] || continue
    id=$(< "$dev/device")
    case $(< "$dev/vendor") in
      0x1002) amd=$(bus_id "${dev##*/}") ;;
      0x8086) intel=$(bus_id "${dev##*/}") ;;
      0x10de)
        if ((id >= 0x1e00)); then
          nvidia=nvidia
        elif ((id >= 0x1340)); then
          nvidia="nvidia-legacy"
        else
          nvidia=too-old
        fi
        nvidia_bus=$(bus_id "${dev##*/}")
        ;;
    esac
    cards+=("$(lspci -s "${dev##*/}" 2> /dev/null | sed 's/^[^:]*:[^:]*: //; s/ (rev .*//' || true)")
  done
}

# The whole disks, with the free space that follows each other. Removable and tiny ones stay out.
detect_disks() {
  local name live
  live=$(live_disk)
  while read -r name; do
    [ "/dev/$name" != "$live" ] || continue
    lsblk -Jbo NAME,PATH,SIZE,MODEL,SERIAL,TRAN,ROTA,RM,RO,TYPE,PTTYPE,FSTYPE,LABEL,UUID,PARTUUID,PARTLABEL,PARTTYPENAME,PARTN,START,MOUNTPOINTS "/dev/$name" \
      | jq --argjson gaps "$(gaps "/dev/$name")" --arg id "$(disk_id "/dev/$name")" '
        .blockdevices[0] | any(.children[]?; .parttypename == "EFI System") as $efi | {
          path, size, model: (.model // ""), transport: (.tran // ""), spinning: .rota, removable: .rm, table: (.pttype // ""),
          id: $id, files: (.fstype != null), free: ([$gaps[].size] | max // 0),
          # One NTFS partition alone is a disk for files, Windows also has its boot partition.
          windows: ([.children[]? | select(.fstype == "ntfs" or .fstype == "BitLocker")] | length > 1
            or (length > 0 and $efi)),
          linux: any(.children[]?; .fstype == "btrfs" or .fstype == "ext4" or .fstype == "xfs" or .fstype == "crypto_LUKS"),
          used: any(.. | .mountpoints? // empty | .[]?; . != null),
          parts: [.children[]? | {
            path, size, type: (.fstype // ""), label: (.label // ""), name: (.partlabel // ""), efi: (.parttypename == "EFI System"), number: .partn, start,
            id: "\(.partuuid) \(.size) \(.fstype) \(.uuid)",
            used: (.ro or any(.. | .mountpoints? // empty | .[]?; . != null) or (.children | length > 0))
          }]
        }'
  done < <(lsblk -dnro NAME,TYPE,RO,SIZE -b | awk -v min=$((20 * gib)) -v kind="$disk_kind" '$2 == kind && $3 == 0 && $4 >= min { print $1 }') \
    | jq -s .
}

# The disk that this live system started from, it is never offered.
# With Ventoy the image is a file on the drive, behind a device without a name in /dev: only /sys knows the drive.
live_disk() {
  local number path slave
  number=$(findmnt -nro MAJ:MIN /iso 2> /dev/null) || return 0
  path=$(readlink -f "/sys/dev/block/$number")
  while slave=$(find "$path/slaves" -mindepth 1 -print -quit 2> /dev/null) && [ -n "$slave" ]; do
    path=$(readlink -f "$slave")
  done
  [ ! -e "$path/partition" ] || path=${path%/*}
  echo "/dev/${path##*/}"
}

# What tells a disk from another. It is read again just before writing.
disk_id() {
  lsblk -dnbro SIZE,MODEL,SERIAL "$1" 2> /dev/null | sha256sum | cut -c 1-16
}

# The empty spaces of a GPT disk, in sectors: [{ start, end, size in bytes }]
gaps() {
  local sector
  if [ "$(blkid -po value -s PTTYPE "$1" 2> /dev/null)" != gpt ]; then
    echo '[]'
    return
  fi
  sector=$(blockdev --getss "$1")
  sfdisk --list-free --output Start,End,Sectors "$1" 2> /dev/null \
    | awk '$1 ~ /^[0-9]+$/ { print $1, $2, $3 }' \
    | jq -Rn --argjson sector "$sector" '[inputs / " " | map(tonumber) | { start: .[0], end: .[1], size: (.[2] * $sector) }]'
}

# What often spoils an installation, before it starts.
detect_risks() {
  local supply file
  # A battery that empties. The ones of a mouse or a gamepad have the scope "Device".
  battery=null
  for supply in /sys/class/power_supply/*; do
    [ "$(cat "$supply/type" 2> /dev/null)" = Battery ] && [ "$(cat "$supply/scope" 2> /dev/null)" != Device ] || continue
    [ "$(cat "$supply/status" 2> /dev/null)" != Discharging ] || battery=$(cat "$supply/capacity" 2> /dev/null || echo null)
  done
  # Four bytes of flags, then the value.
  secure=false
  for file in /sys/firmware/efi/efivars/SecureBoot-*; do
    [ "$(od -An -tu1 -j4 -N1 "$file" 2> /dev/null | tr -d ' ')" != 1 ] || secure=true
  done
  # NVMe disks that the RAID mode of Intel (RST) hides from Linux.
  hidden=$({ cat /sys/bus/pci/drivers/ahci/*/remapped_nvme 2> /dev/null || true; } | awk '{ sum += $1 } END { print sum + 0 }')
  # Niri, which shows the login screen of DMS, wants a real graphics card.
  virtual=false
  ! systemd-detect-virt -q --vm 2> /dev/null || virtual=true
}

detect() {
  detect_hardware
  detect_risks
  jq -n --arg cpu "$cpu" --arg profile "$profile" --arg amd "$amd" --arg intel "$intel" --arg nvidia "$nvidia" \
    --arg nvidiaBus "$nvidia_bus" --argjson disks "$(detect_disks)" \
    --argjson battery "$battery" --argjson secureBoot "$secure" --argjson hiddenDisks "$hidden" --argjson virtual "$virtual" --argjson unfinished "$(unfinished)" \
    --argjson uefi "$([ -d /sys/firmware/efi ] && echo true || echo false)" \
    --argjson memory "$(awk '/MemTotal/ { print $2 * 1024 }' /proc/meminfo)" \
    '$ARGS.named + { cards: $ARGS.positional }' --args "${cards[@]}"
}

# ---- Room Beside Another System ---- #
# Only reads. Sets $keep, the bytes that a partition cannot give, or $problem.
probe() {
  local facts
  keep=0
  problem=""
  since=0
  case $2 in
    BitLocker) problem=bitlocker ;;
    crypto_LUKS) problem=luks ;;
    ntfs)
      # Windows saves its memory in this file when it hibernates, and with "fast startup" too.
      if [[ $(ntfscat "$1" hiberfil.sys 2> /dev/null | head -c 4 | tr -cd 'a-zA-Z') =~ ^(hibr|HIBR)$ ]]; then
        problem=hibernated
      elif facts=$(LC_ALL=C ntfsresize --info --no-progress-bar "$1" 2>&1); then
        keep=$(awk '/You might resize at/ { print $5 }' <<< "$facts")
        [ -n "$keep" ] || problem=full
      elif [[ $facts == *"olume is full"* ]]; then
        problem=full
      else
        problem=dirty
      fi
      ;;
    ext4)
      facts=$(LC_ALL=C dumpe2fs -h "$1" 2> /dev/null || true)
      if [[ $facts != *"Filesystem state:"* || $facts == *"with errors"* ]]; then
        problem=dirty
      else
        keep=$(LC_ALL=C resize2fs -P "$1" 2> /dev/null | awk '{ print $NF }')
        keep=$((${keep:-0} * $(awk '/^Block size:/ { print $3 }' <<< "$facts")))
        since=$(date -d "$(sed -n 's/^Filesystem created: *//p' <<< "$facts")" +%s 2> /dev/null || echo 0)
        ((keep > 0)) || problem=dirty
      fi
      ;;
    btrfs)
      facts=$(btrfs inspect-internal dump-super "$1" 2> /dev/null || true)
      keep=$(awk '$1 == "dev_item.bytes_used" { print $2 }' <<< "$facts")
      if [ -z "$keep" ]; then
        problem=dirty
      elif [ "$(awk '$1 == "num_devices" { print $2 }' <<< "$facts")" != 1 ]; then
        problem=kind
      fi
      # The first folders of a system are as old as its installation.
      since=$(btrfs inspect-internal dump-tree -t root "$1" 2> /dev/null | awk '$1 == "otime" && $2 > 0 { print int($2) }' | sort -n | head -n 1 || true)
      since=${since:-0}
      ;;
    *) problem=kind ;;
  esac
  filled=$keep
  # A full system does not work: it keeps some space for its updates.
  if [ -z "$problem" ]; then
    local margin=$((5 * gib))
    [ "$2" != ntfs ] || margin=$((10 * gib))
    keep=$((keep + (keep / 10 > margin ? keep / 10 : margin)))
  fi
}

# The best place for NihilityOS: a partition that can get smaller, with the empty space behind it, or the largest gap.
# { part or null, first and last sector of the place, total and most in bytes, least, problem, systems to replace }
room() {
  local disk=$1 sector path type id used number start end size keep problem since filled parts="" table
  table=$(blkid -po value -s PTTYPE "$disk" 2> /dev/null || true)
  sector=$(blockdev --getss "$disk")
  if [ "$table" = gpt ]; then
    while IFS=$'\t' read -r path type id used number start size; do
      # lsblk always counts the start in sectors of 512 bytes.
      start=$((start * 512 / sector))
      end=$((start + size / sector - 1))
      if [ "$used" = true ]; then
        keep=0
        since=0
        filled=0
        problem=open
      else
        probe "$path" "$type"
      fi
      parts+=$(jq -n --arg path "$path" --arg type "$type" --arg id "$id" --arg problem "$problem" --argjson number "$number" \
        --argjson start "$start" --argjson end "$end" --argjson size "$size" --argjson keep "$keep" \
        --argjson since "$since" --argjson filled "$filled" '$ARGS.named')
    done < <(disk_parts "$disk")
  fi
  jq -s --argjson gaps "$(gaps "$disk")" --argjson sector "$sector" --argjson mib "$mib" --argjson least "$((min_size * gib))" \
    --arg table "$table" '
    ($gaps | max_by(.size) // { start: 0, end: 0, size: 0 }) as $gap
    | ($mib / $sector) as $align
    | map(. as $part | ([$gaps[] | select(.start > $part.end and .start - $part.end <= 2 * $align)][0]) as $next
        | . + { last: ($next.end // .end), after: ($next.size // 0) }
        | . + { most: (if .problem == "" then .size - .keep + .after else 0 end) }) as $parts
    | ($parts | max_by(.most)) as $best
    | ($parts | map(select(.problem != "")) | max_by(.size).problem) as $stuck
    | if $best != null and $best.most >= $least and $best.most > $gap.size then
        { part: $best, first: $best.start, last: $best.last, total: ($best.size + $best.after), most: $best.most }
      elif $gap.size >= $least then
        { part: null, first: $gap.start, last: $gap.end, total: $gap.size, most: $gap.size }
      else
        { part: null, first: 0, last: 0, total: 0, most: 0 }
      end
    | .most = ([(.most / $mib | floor) - 2, 0] | max) * $mib
    | .least = $least
    | .problem = (if $table != "gpt" then "table" elif $stuck then $stuck elif .most < $least then "full" else "" end)
  ' <<< "$parts" | jq --argjson systems "$(systems "$disk" "$(jq -s . <<< "$parts")")" '. + { $systems }'
}

# ---- Systems To Replace ---- #
# The large partitions, one by one. A NihilityOS also gives its own boot partition, the one just before it.
systems() {
  local disk=$1 all one boot
  all=$(detect_disks | jq --arg disk "$disk" --argjson found "$2" --argjson mib "$mib" '
    ([.[] | select(.path == $disk) | .parts[]]) as $parts
    | [$found[] | . as $one
      | select(.type | IN("vfat", "swap", "swsuspend", "linux_raid_member", "LVM2_member", "zfs_member") | not)
      | select((.type == "btrfs" and .problem == "kind") | not)
      | ($parts[] | select(.path == $one.path)) as $part
      | select($part.efi | not)
      | { path, id, type, number, size, since, filled, label: $part.label, used: (.problem == "open"),
          start: $part.start, end: ($part.start + ($part.size / 512) - 1),
          boot: (if $part.name != "NihilityOS" then null else
            [$parts[] | select(.name == "NIHILITY-BOOT" and .efi and (.used | not))
              | select(($part.start - .start - .size / 512) as $gap | $gap >= 0 and $gap <= 2 * $mib / 512)
              | { path, id, number, start, size }][0] end) }]')
  while read -r one; do
    boot=$(jq -r '.boot.path // empty' <<< "$one")
    if [ -n "$boot" ] && ! owns_boot "$(jq -r .path <<< "$one")" "$boot"; then one=$(jq -c '.boot = null' <<< "$one"); fi
    jq '. + { size: (.size + (.boot.size // 0)) }' <<< "$one"
  done < <(jq -c '.[]' <<< "$all") | jq -s --argjson least "$((min_size * gib))" 'map(select(.size >= $least))'
}

# A boot partition can serve several systems. It only goes with this one when all its lines start versions that this one has.
owns_boot() {
  local work entry version mine=true
  work=$(mktemp -d)
  mkdir "$work"/{system,boot}
  if mount -o ro,rescue=nologreplay,subvol=@nix "$1" "$work/system" 2> /dev/null && mount -o ro "$2" "$work/boot" 2> /dev/null; then
    for entry in "$work"/boot/loader/entries/*.conf; do
      [ -e "$entry" ] || continue
      version=$(sed -n 's|^options .*init=/nix/store/\([^/ ]*\)/.*|\1|p' "$entry")
      # The line of Windows is written by windows-boot, with a copy of its files.
      if [ -n "$version" ]; then [ -e "$work/system/store/$version" ] || mine=false; elif [ "${entry##*/}" != windows.conf ]; then mine=false; fi
    done
    for entry in "$work"/boot/EFI/*/; do
      case $(basename "$entry" | tr '[:upper:]' '[:lower:]') in
        boot | systemd | linux | nixos | menu | '*') ;;
        microsoft) [ -e "$work/boot/EFI/Menu" ] || mine=false ;;
        *) mine=false ;;
      esac
    done
  else
    mine=false
  fi
  umount "$work/boot" 2> /dev/null || true
  umount "$work/system" 2> /dev/null || true
  rmdir "$work"/{system,boot} "$work" 2> /dev/null || true
  "$mine"
}

# The large partitions: systems keep the small ones for themselves.
disk_parts() {
  detect_disks | jq -r --arg disk "$1" --argjson min "$((min_size * gib / 3))" '
    .[] | select(.path == $disk) | (any(.parts[]; .type == "swsuspend")) as $asleep
    | .parts[] | select(.size >= $min)
    | [.path, (.type | if . == "" then "unknown" else . end), .id, (.used or ($asleep and .type != "ntfs")), .number, .start, .size] | @tsv'
}

# ---- Unfinished Installation ---- #
# From the moment the disk is ready until the end, the new system holds this note. It has the answers, never the password.
note_file=nihility-unfinished.json

write_note() {
  local file=$target/nix/$note_file
  jq -n --slurpfile answers "$answers" --arg root "$(lsblk -dnro PARTUUID "$root_dev")" --arg boot "$(lsblk -dnro PARTUUID "$boot_dev")" \
    --arg home "$([ -z "$home_dev" ] || lsblk -dnro PARTUUID "$home_dev")" --arg oldBoot "$old_boot" --arg before "$before" \
    --argjson bare "$bare" '$ARGS.named + { answers: $answers[0], own: $ARGS.positional }' --args "${own[@]#"$target"}" > "$file.new"
  sync "$file.new"
  mv "$file.new" "$file"
  sync --file-system "$file"
  noted=true
}

# The note of one partition, only when its system was never started and its partitions are all there.
read_note() {
  local work id note="" path=$1
  id=$(lsblk -dnro PARTUUID "$path")
  work=$(mktemp -d)
  if [ -n "$id" ] && mount -o ro,rescue=nologreplay "$path" "$work" 2> /dev/null; then
    [ -e "$work/@/var/lib/systemd/random-seed" ] || note=$(cat "$work/@nix/$note_file" 2> /dev/null || true)
    umount "$work" || umount -l "$work"
  fi
  rmdir "$work" || true
  jq -ce --arg id "$id" --argjson ids "$(lsblk -Jo PARTUUID | jq '[.. | .partuuid? // empty]')" \
    'select(.root == $id and (.boot | IN($ids[])) and (.home == "" or (.home | IN($ids[])))) | . + { id: $id }' <<< "$note" 2> /dev/null || true
}

# The first one that is found, or null. The largest part of the answers is only for the script.
unfinished() {
  local path type
  while read -r path; do
    type=$(lsblk -dnro TYPE "/dev/$(lsblk -dnro PKNAME "$path")")
    [ "$type" != "$disk_kind" ] || read_note "$path" | jq -c --arg path "$path" \
      '{ id, path: $path, mode: .answers.mode, username: .answers.username, hostname: .answers.hostname, preset: .answers.preset, shell: .answers.shell }'
  done < <(lsblk -Jo PATH,FSTYPE,LABEL,PARTN,MOUNTPOINTS | jq -r '.. | objects | select(.path? and .partn != null and .fstype == "btrfs" and .label == "NihilityOS" and all(.mountpoints[]; . == null)) | .path') \
    | jq -s '.[0]'
}

# Sets $note and the partitions from the id that detect gave.
find_note() {
  local path
  # The second kind is the one of an MBR disk.
  [[ $1 =~ ^([0-9a-f-]{36}|[0-9a-f]{8}-[0-9a-f]{2,})$ ]] || die answers "the installation to go on with is not valid: $1"
  path=$(readlink -f "$part/$1")
  [ -b "$path" ] || die disk-changed "the partition of this installation is not there any more"
  [ "$(lsblk -dnro TYPE "/dev/$(lsblk -dnro PKNAME "$path")")" = "$disk_kind" ] || die disk "$path is not on a disk that can be used"
  [ -z "$(lsblk -dnro MOUNTPOINTS "$path")" ] || die disk-used "something is still open on $path"
  note=$(read_note "$path")
  [ -n "$note" ] || die disk-changed "there is no unfinished installation on $path"
  mode=$(jq -r .answers.mode <<< "$note")
}

# The space comes back. Only partitions that this installer made, on the disk of the note.
forget() {
  local boot name
  find_note "$1"
  root_id=$(jq -r .root <<< "$note")
  boot_id=$(jq -r .boot <<< "$note")
  boot=$(readlink -f "$part/$boot_id")
  disk=$(disk_of "$(readlink -f "$part/$root_id")")
  name=$(lsblk -dnro PARTLABEL "$boot")
  if [ "$mode" = beside ] && [ "$name" = NIHILITY-BOOT ] && [ "$(disk_of "$boot")" = "$disk" ] \
    && [ "$(lsblk -dnro PARTLABEL "$part/$root_id")" = NihilityOS ] && [ -z "$(lsblk -dnro MOUNTPOINTS "$boot")" ] \
    && owns_boot "$part/$root_id" "$boot"; then
    # The boot partition only goes when no other system started to use it.
    remove_partitions
    return
  fi
  work=$(mktemp -d)
  mount -o subvol=@nix "$part/$root_id" "$work"
  rm -f "$work/$note_file"
  release "$work"
  rmdir "$work"
}

# ---- Answers ---- #
# The window checks them too. They end in Nix files and in commands, so nothing else than this goes through.
valid() {
  local value
  value=$(answer "$1")
  [[ $value =~ ^($2)$ ]] || die answers "$1 is not valid: $value"
}
valid_list() {
  local value
  while read -r value; do
    [[ $value =~ ^($2)$ ]] || die answers "$1 is not valid: $value"
  done < <(jq -r "$1[]?" "$answers")
}

check_answers() {
  jq -e 'type == "object"' "$answers" > /dev/null || die answers "the answers cannot be read"
  valid .username '[a-z][a-z0-9_-]{0,30}'
  case $(answer .username) in
    root | nixos | greeter | nobody | wheel | users | nixbld*) die answers "this user name is taken by the system" ;;
  esac
  valid .hostname '[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?'
  valid .timeZone '[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*'
  valid .locale '[a-z]{2,3}_[A-Z]{2}\.UTF-8(@[a-z]+)?'
  valid .keyboard '[a-z]{2,8}(,[a-z]{2,8})*'
  valid .keyboardVariant '[a-zA-Z0-9_,-]*'
  valid .preset 'complete|custom|minimal'
  valid .shell 'dms|noctalia|none'
  [ "$(answer .shell)" != none ] || [ "$(answer .preset)" = minimal ] || die answers "this preset needs a shell"
  valid .cpu 'amd|intel'
  valid .profile 'desktop|laptop'
  valid_list .gpu 'amd|intel|nvidia|nvidia-legacy|prime'
  if jq -e '.gpu | index("prime")' "$answers" > /dev/null; then
    jq -e '.gpu | index("nvidia") and (index("intel") or index("amd"))' "$answers" > /dev/null \
      || die answers "a hybrid laptop needs both of its graphics cards"
  fi
}

# ---- Configuration ---- #
# The three presets only change what goes in vars.nix.
write_vars() {
  detect_hardware
  jq -r --arg nvidiaBus "$nvidia_bus" --arg intel "$intel" --arg amd "$amd" '
    def list: if length == 0 then "[ ]" else "[ " + (map("\"" + . + "\"") | join(" ")) + " ]" end;
    ((.gpu | index("prime")) != null) as $prime
    | "# ---- Variables ---- #
{
  username = \"\(.username)\";
  hostname = \"\(.hostname)\";
  configDir = \".local/share/nihilityos\";
  stateVersion = \"\($ENV.NIHILITY_STATE_VERSION)\";

  # ---- Region ---- #
  timeZone = \"\(.timeZone)\";
  locale = \"\(.locale)\";
  keyboard = \"\(.keyboard)\";
  keyboardVariant = \"\(.keyboardVariant // "")\";

  # ---- Profile ---- #
  # Chosen during the installation. The settings of the other profiles are not in config/, so keep these two.
  # shell: the bar and the launcher around Umbriel. The switch of Nihility Customisation changes it. With none, the whole desktop comes from Nihility Center.
  # dotfiles: the look and the shortcuts of NihilityOS. Without it, every app keeps its own.
  shell = \"\(if .preset == "minimal" then "none" else .shell end)\";
  dotfiles = \(.preset == "complete");

  # ---- Backups ---- #
  # A folder on another disk that also gets the backups, empty for none.
  backupCopy = \"\";

  # ---- Hardware ---- #
  # Files of modules/gpu and modules/profiles, in NihilityOS.
  cpuVendor = \"\(.cpu)\";
  gpu = \(.gpu | list);\(if $prime then "
  prime = {
    nvidiaBusId = \"\($nvidiaBus)\";
    \(if .gpu | index("intel") then "intelBusId = \"\($intel)\"" else "amdgpuBusId = \"\($amd)\"" end);
  };" else "" end)
  profile = \"\(.profile)\";
  steamScale = \"1\";
}"
  ' "$answers" > "$1/vars.nix"
}

write_config() {
  local folder=$1 shell
  mkdir -p "$folder"
  cp -rT --no-preserve=mode,ownership "$template" "$folder"
  chmod -R u+w "$folder"
  # Another address than the one of the template, to try a version that is not online.
  [ -z "${NIHILITY_SOURCE:-}" ] || sed -i "s|github:Yuna404/NihilityOS|$NIHILITY_SOURCE|" "$folder/flake.nix"
  write_vars "$folder"
  # The system comes from NihilityOS. Here, only the settings of the chosen preset and shell stay.
  shell=$(answer .shell)
  case $(answer .preset) in
    complete) rm -r "$folder/config/umbriel-starter" ;;
    custom)
      find "$folder/config" -mindepth 1 -maxdepth 1 ! -name proton ! -name mimeapps.list ! -name umbriel-starter -exec rm -r {} +
      rm "$folder/config/umbriel-starter/apps-bare.toml"
      ;;
    minimal)
      find "$folder/config" -mindepth 1 -maxdepth 1 ! -name proton -exec rm -r {} +
      ;;
  esac
  case $shell in
    dms) rm -rf "$folder/config/noctalia" "$folder"/config/*/{shells/noctalia.toml,noctalia.json} ;;
    noctalia) rm -rf "$folder"/config/{dms,dankcal} "$folder"/config/*/{shells/dms.toml,dms.json} ;;
  esac
  # "From nothing": the desktop is in the list of Nihility Center, so it can be replaced there.
  # Without "basics", Umbriel leaves the terminal and the launcher to the list.
  if [ "$(answer .preset)" = minimal ]; then
    jq -n --arg shell "$shell" '{ flathub: [], nixpkgs: (["foot", "fuzzel"] + ({ dms: ["dux-shell"], noctalia: ["noctalia"] }[$shell] // [])), services: ["tuigreet", "umbriel"],
      settings: { umbriel: [{ path: ["basics"], value: false }] } }' > "$folder/nihility-center.json"
  fi
}

# ---- Chosen Partitions ---- #
# Sets the variable $1 to the partition that was chosen as .parts.<name>, after the checks.
chosen_part() {
  local -n chosen=$1
  local name=$2 facts
  chosen=$(answer ".parts.$name.path")
  [[ $chosen =~ ^/dev/[a-zA-Z0-9/_-]+$ ]] || die answers "the partition for $name is not valid: $chosen"
  [ -b "$chosen" ] || die disk-changed "$chosen is not there any more"
  facts=$(detect_disks | jq --arg path "$chosen" '[.[] | . as $disk | .parts[] | select(.path == $path) | . + { table: $disk.table }][0]')
  [ "$facts" != null ] || die disk "$chosen is not a partition that can be used"
  [ "$(jq -r .id <<< "$facts")" = "$(answer ".parts.$name.id")" ] || die disk-changed "$chosen is not the partition that was chosen"
  [ "$(jq -r .used <<< "$facts")" = false ] || die disk-used "something is still open on $chosen"
  part_type=$(jq -r .type <<< "$facts")
  part_size=$(jq -r .size <<< "$facts")
  part_table=$(jq -r .table <<< "$facts")
}

check_parts() {
  local part_type part_size part_table
  chosen_part root_dev root
  ((part_size >= min_size * gib)) || die disk-small "$root_dev is too small, $min_size GB are needed"

  # A boot partition can hold the files of Windows: one that is already FAT is never erased.
  chosen_part boot_dev boot
  [[ $part_type =~ ^(vfat|)$ ]] || die answers "$boot_dev is not a boot partition"
  [ "$part_table" = gpt ] || die answers "the disk of $boot_dev has no GPT table"
  ((part_size >= 500 * 1024 * 1024)) || die disk-small "$boot_dev is too small, 500 MB are needed"
  boot_format=$([ "$part_type" = vfat ] && echo false || echo true)

  home_dev=""
  home_format=false
  if [ -n "$(answer .parts.home.path)" ]; then
    chosen_part home_dev home
    [[ $part_type =~ ^(btrfs|ext4|xfs|f2fs|)$ ]] || die answers "$home_dev cannot be used for /home"
    if [ -z "$part_type" ] || [ "$(answer .parts.home.format)" = true ]; then home_format=true; fi
  fi
  [ "$(printf '%s\n' "$root_dev" "$boot_dev" "${home_dev:-none}" | sort -u | wc -l)" = 3 ] || die answers "the same partition was chosen twice"
}

# ---- Disk ---- #
# Everything is read again here: the disk can have changed since the question.
check_disk() {
  local size need
  mode=$(answer .mode)
  if [ "$mode" = manual ]; then
    check_parts
    return
  fi
  disk=$(answer .disk)
  [[ $mode =~ ^(erase|beside|replace)$ ]] || die answers "what to do with the disk is not known: $mode"
  [ -b "$disk" ] || die disk "$disk is not a disk"
  [ "$(lsblk -dnro TYPE "$disk")" = "$disk_kind" ] || die disk "$disk is not a whole disk"
  [ "$(lsblk -dnro RO "$disk")" = 0 ] || die disk "$disk is read-only"
  [ "$disk" != "$(live_disk)" ] || die disk "$disk is the live USB"
  [ "$(disk_id "$disk")" = "$(answer .diskId)" ] || die disk-changed "$disk is not the disk that was chosen"
  if lsblk -nro MOUNTPOINTS "$disk" | grep -q .; then
    die disk-used "something is still open on $disk"
  fi
  if [ "$(lsblk -nro TYPE "$disk" | grep -cvE '^(disk|part|loop)$')" != 0 ]; then
    die disk-used "$disk is part of a RAID, LVM or encrypted volume that is open"
  fi

  need=$((min_size * gib))
  if [ "$mode" = erase ]; then
    size=$(blockdev --getsize64 "$disk")
    ((size >= need)) || die disk-small "$((size / gib)) GB are not enough, $min_size GB are needed"
    return
  fi
  place=$(room "$disk")
  if [ "$mode" = replace ]; then
    # The same partition, and the same boot partition with it.
    replaced=$(jq -c --slurpfile answers "$answers" '
      $answers[0].system as $chosen | .systems[] | select(.id == $chosen.id and .path == $chosen.path and (.boot.id // "") == $chosen.boot)' <<< "$place")
    [ -n "$replaced" ] || die disk-changed "the partitions are not the ones that were chosen"
    [ "$(jq .used <<< "$replaced")" = false ] || die disk-used "this system is still open"
    return
  fi
  valid .size '[0-9]{1,16}'
  size=$(answer .size)
  [ "$(jq -r '.part.id // ""' <<< "$place")" = "$(answer .partId)" ] || die disk-changed "the partitions are not the ones that were chosen"
  ((size >= need)) || die disk-small "$((size / gib)) GB are not enough, $min_size GB are needed"
  ((size <= $(jq .most <<< "$place"))) || die disk-small "the system that is there needs more space"
}

# The new partitions are at the end of their place. Sizes are in sectors, the starts are on a whole MiB.
plan() {
  local start=0 end=0 middle=0 sector align part_end
  shrink=""
  old_boot=""
  old_parts=()
  [ "$mode" != manual ] || return 0
  boot_id=$(cat /proc/sys/kernel/random/uuid)
  root_id=$(cat /proc/sys/kernel/random/uuid)
  actions=()
  if [ "$mode" = erase ]; then
    actions+=("sgdisk --zap-all $disk")
  elif [ "$mode" = replace ]; then
    # Its place exactly, from its boot partition when it has its own. lsblk counts in sectors of 512 bytes.
    sector=$(blockdev --getss "$disk")
    align=$((mib / sector))
    start=$((($(jq '.boot.start // .start' <<< "$replaced") * 512 / sector + align - 1) / align * align))
    middle=$((start + boot_size * gib / sector))
    end=$((($(jq .end <<< "$replaced") + 1) * 512 / sector - 1))
    mapfile -t old_parts < <(jq -r '.boot.path // empty, .path' <<< "$replaced")
    old_boot=$(jq -r '.boot.id // "" | split(" ")[0] // ""' <<< "$replaced")
    actions+=("sgdisk$(jq -r '[.boot.number // empty, .number] | map(" --delete=\(.)") | add' <<< "$replaced") $disk")
  else
    sector=$(blockdev --getss "$disk")
    align=$((mib / sector))
    end=$(jq .last <<< "$place")
    start=$(((end + 1 - $(answer .size) / sector) / align * align))
    middle=$((start + boot_size * gib / sector))
    if [ "$(jq .part <<< "$place")" != null ]; then
      part_end=$(jq .part.end <<< "$place")
      if ((start <= part_end)); then
        shrink=$(jq -r .part.path <<< "$place")
        shrink_type=$(jq -r .part.type <<< "$place")
        shrink_number=$(jq .part.number <<< "$place")
        shrink_sectors=$((start - $(jq .part.start <<< "$place")))
        shrink_size=$((shrink_sectors * sector))
        ((shrink_size >= $(jq .part.keep <<< "$place"))) || die disk-small "$shrink needs more space"
      fi
    fi
  fi
  # "0" is the first free number, or the first or last free place.
  actions+=(
    "sgdisk --new=0:$start:+${boot_size}G --typecode=0:ef00 --change-name=0:NIHILITY-BOOT --partition-guid=0:$boot_id $disk"
    "sgdisk --new=0:$middle:$end --typecode=0:8304 --change-name=0:NihilityOS --partition-guid=0:$root_id $disk"
  )
}

# The files first, then the edge of the partition: if it stops between the two, nothing is lost.
make_room() {
  local folder=$work/other id size
  step shrink
  info "$shrink gets smaller: $((shrink_size / gib)) GB are left to it. Do not turn off the computer."
  # A stop in the middle would break the other system.
  trap '' INT TERM HUP
  case $shrink_type in
    ntfs)
      ntfsresize --no-action --no-progress-bar --size "$shrink_size" "$shrink" || die shrink "$shrink cannot get smaller"
      ntfsresize --no-progress-bar --size "$shrink_size" "$shrink" <<< y || die shrink "$shrink could not get smaller"
      ;;
    ext4)
      # 1 means that small mistakes were repaired.
      e2fsck -f -p "$shrink" || [ $? -eq 1 ] || die shrink "$shrink has mistakes that need a repair"
      resize2fs "$shrink" "$((shrink_size / 1024))K" || die shrink "$shrink could not get smaller"
      ;;
    btrfs)
      id=$(btrfs inspect-internal dump-super "$shrink" | awk '$1 == "dev_item.devid" { print $2 }')
      mkdir "$folder"
      mount "$shrink" "$folder" || die shrink "$shrink could not be read"
      if ! btrfs filesystem resize "$id:$shrink_size" "$folder"; then
        release "$folder"
        die shrink "$shrink could not get smaller"
      fi
      release "$folder"
      ;;
    *) die shrink "$shrink cannot get smaller" ;;
  esac
  sync
  sgdisk --backup="/tmp/partitions-before.gpt" "$disk" > /dev/null
  # Only the size changes: the type, the name and the ids stay.
  echo ",$shrink_sectors" | sfdisk --quiet --no-reread --no-tell-kernel --partno "$shrink_number" "$disk" || die shrink "the size of $shrink could not be written"
  read_again
  size=$(blockdev --getsize64 "$shrink" 2> /dev/null || echo 0)
  [ "$size" = "$shrink_size" ] || die shrink "$shrink does not have the size it should"
  trap 'exit 130' INT TERM HUP
}

# Linux reads the partitions again: they are gone for a moment.
read_again() {
  partprobe "$disk" 2> /dev/null || true
  udevadm settle --timeout=20 2> /dev/null || true
}

show_plan() {
  local action
  if [ "$mode" = manual ]; then
    lsblk -o PATH,SIZE,FSTYPE,LABEL "$root_dev" "$boot_dev" ${home_dev:+"$home_dev"}
    info "  /      $root_dev: erased"
    info "  /boot  $boot_dev: $("$boot_format" && echo erased || echo "kept, NihilityOS adds its files")"
    [ -z "$home_dev" ] || info "  /home  $home_dev: $("$home_format" && echo erased || echo kept)"
    return
  fi
  info "Disk: $disk ($(lsblk -dnro MODEL "$disk")), $mode"
  sfdisk --list "$disk" 2> /dev/null | tail -n +2 || true
  [ -z "$shrink" ] || info "  $shrink ($shrink_type) gets smaller: $((shrink_size / gib)) GB"
  [ "$mode" != replace ] || info "  erased: ${old_parts[*]}"
  for action in "${actions[@]}"; do info "  $action"; done
  info "  mkfs.fat -F 32 -n NIHILITY $part/$boot_id"
  info "  mkfs.btrfs -L NihilityOS $part/$root_id"
}

# Without a chosen partition, /home is a subvolume of the system.
prepare_disk() {
  step disk
  show_plan
  [ -z "$shrink" ] || make_room
  step disk
  if [ "$mode" = manual ]; then prepare_parts; else make_parts; fi

  wipefs --all --force "$root_dev" > /dev/null
  mkfs.btrfs --force --quiet --label NihilityOS "$root_dev"
  if "$home_format"; then
    wipefs --all --force "$home_dev" > /dev/null
    mkfs.btrfs --force --quiet --label Home "$home_dev"
  fi

  mkdir -p "$target"
  mounted=true
  mount "$root_dev" "$target"
  btrfs --quiet subvolume create "$target/@"
  btrfs --quiet subvolume create "$target/@nix"
  [ -n "$home_dev" ] || btrfs --quiet subvolume create "$target/@home"
  release "$target"
  mount_target
}

mount_target() {
  local options
  mkdir -p "$target"
  mounted=true
  mount -o subvol=@,$btrfs_options "$root_dev" "$target"
  mkdir -p "$target"/{home,nix,boot}
  mount -o subvol=@nix,$btrfs_options "$root_dev" "$target/nix"
  mount -o fmask=0077,dmask=0077 "$boot_dev" "$target/boot"
  if [ -z "$home_dev" ]; then
    mount -o subvol=@home,$btrfs_options "$root_dev" "$target/home"
    return
  fi
  mount -o noatime "$home_dev" "$target/home"
  [ "$(findmnt -nro FSTYPE "$target/home")" = btrfs ] || return 0
  # The /home of another system is often a subvolume with this name.
  options=$btrfs_options
  if btrfs subvolume show "$target/home/@home" > /dev/null 2>&1; then options+=,subvol=@home; fi
  release "$target/home"
  mount -o "$options" "$home_dev" "$target/home"
}

# Only the boot partition: it must be able to take the system before anything is erased.
prepare_parts() {
  local check free ids id
  if "$boot_format"; then
    mkfs.fat -F 32 -n NIHILITY "$boot_dev" > /dev/null
  else
    check=$work/boot
    mkdir "$check"
    mount -o ro "$boot_dev" "$check" || die disk "$boot_dev could not be read"
    free=$(df --output=avail -B1 "$check" | tail -n 1)
    release "$check"
    ((free >= 300 * 1024 * 1024)) || die boot-full "$boot_dev has only $((free / 1024 / 1024)) MB left, 300 MB are needed"
  fi
  # The firmware and systemd-boot only look at partitions of this type.
  if [ "$(lsblk -dnro PARTTYPE "$boot_dev")" != c12a7328-f81f-11d2-ba4b-00a0c93ec93b ]; then
    ids=$(lsblk -dnro PARTUUID "$root_dev" "$boot_dev" ${home_dev:+"$home_dev"})
    disk=$(disk_of "$boot_dev")
    sgdisk --typecode="$(lsblk -dnro PARTN "$boot_dev"):ef00" "$disk" > /dev/null || die disk "$boot_dev could not become a boot partition"
    read_again
    for id in $ids; do wait_for "$id"; done
  fi
}

make_parts() {
  local action old
  if [ "$mode" = erase ]; then
    # The partitions first, then the disk. Exact names: /dev/sda* would also be /dev/sdaa.
    lsblk -nro PATH "$disk" | tac | while read -r old; do wipefs --all --force "$old" > /dev/null; done
  fi
  for old in "${old_parts[@]}"; do wipefs --all --force "$old" > /dev/null || die disk "$old could not be erased"; done
  for action in "${actions[@]}"; do
    # shellcheck disable=SC2086 # Made just above, without spaces in the values.
    $action > /dev/null || die disk "the partitions could not be written"
  done
  read_again
  wait_for "$boot_id"
  wait_for "$root_id"

  mkfs.fat -F 32 -n NIHILITY "$part/$boot_id" > /dev/null
  boot_dev=$part/$boot_id
  root_dev=$part/$root_id
  home_dev=""
  home_format=false
}

# The firmware keeps a line for each boot partition, also when it is gone.
forget_boot() {
  local line
  while read -r line; do
    efibootmgr --quiet --bootnum "$line" --delete-bootnum || true
  done < <(efibootmgr 2> /dev/null | awk -v id="${1,,}" 'index(tolower($0), id) && /^Boot[0-9A-Fa-f]{4}/ { print substr($1, 5, 4) }')
}

disk_of() { echo "/dev/$(lsblk -dnro PKNAME "$1")"; }

# The desktop of the USB drive looks into new partitions: they can be busy for a moment.
release() {
  local try
  for try in {1..20}; do
    umount "$1" 2> /dev/null && return
    sleep 0.3
  done
  die disk "$1 is still in use after ${try} tries"
}

wait_for() {
  local try
  for try in {1..50}; do
    [ -b "$part/$1" ] && return
    sleep 0.2
  done
  die disk "the new partition $1 did not appear after ${try} tries"
}

# ---- Installation ---- #
# The files of the small desktop. Its shell opens with the session.
write_bare() {
  local starter=$template/config/umbriel-starter shell
  shell=$(answer .shell)
  install -D -m 644 "$starter/config.toml" "$1/config.toml"
  install -m 644 "$starter/apps-bare.toml" "$1/apps.toml"
  # The Umbriel of nixpkgs is older, it does not have the window switcher.
  sed -i 's/"window-switcher-hold all"/"window-focus-last"/' "$1/config.toml"
  case $shell in
    dms) sed -i 's/^autostart = \[/&"dms run", /' "$1/apps.toml" ;;
    noctalia) sed -i 's/^autostart = \[/&"noctalia", /' "$1/apps.toml" ;;
  esac
  if [ "$shell" = none ]; then
    sed -i 's/"Mod+Space"/"Mod+A"/' "$1/apps.toml"
  else
    install -m 644 "$starter/shells/$shell.toml" "$1/shell.toml"
  fi
}

# The highest folder that has to be made for this one: the person must own them all.
created() {
  local path=$1
  while [ ! -e "${path%/*}" ]; do path=${path%/*}; done
  printf '%s\n' "$path"
}

# CachyOS only keeps its newest kernel online: an older USB drive has to ask for that one.
fresh_kernel() {
  step prepare
  export XDG_CACHE_HOME=$target/nix/installer-cache
  # The versions of today, not the ones of the USB drive.
  retry nix flake lock "$1" || die download "NihilityOS could not be downloaded"
  until nix build --no-link --store "$target" --extra-substituters 'auto?trusted=1' "$1#$2.system.modulesTree"; do
    # Without a network, nothing says that the kernel is gone.
    if online; then break; fi
    wait_online || die download "the connection did not come back"
  done
  [ ! -e "$target/nix/store/$(basename "$(nix eval --raw "$1#$2.boot.kernelPackages.kernel.modules.outPath" 2> /dev/null || echo none)")" ] || return 0
  info "This version of the kernel is not online any more, taking the newest one."
  retry nix flake update nihilityos/nix-cachyos-kernel --flake "$1" || die download "the newest kernel could not be found"
}

list_packages() { nix build --dry-run --store "$target" "$1" > "$work/plan" 2>&1; }

# Counts what Nix has to do, so the bar follows something real.
build() {
  local flake=$1 total done=0 line percent=0 last=0
  retry list_packages "$flake" || {
    cat "$work/plan" >&2
    die download "the sources could not be downloaded"
  }
  total=$(grep -cE '^ +/nix/store/' "$work/plan" || true)
  step download
  info "$total packages to bring"
  printf '@size %d\n' "$(sed -n 's/.*will be fetched (\([0-9.]*\) \([KMGT]\)iB download.*/\1\2/p' "$work/plan" | numfmt --from=iec 2> /dev/null || echo 0)"

  # The build stays in the store of the new system, the memory of the live system is too small for it.
  retry nix build --store "$target" --extra-substituters 'auto?trusted=1' --print-build-logs --log-format raw \
    --out-link "$work/system" "$flake" 2>&1 | while IFS= read -r line; do
    printf '%s\n' "$line"
    if [[ $line == "copying path "* || $line == "building '"* ]]; then
      done=$((done + 1))
      percent=$((total > 0 ? done * 100 / total : 0))
      percent=$((percent > 99 ? 99 : percent))
      if [ "$percent" -gt "$last" ]; then
        last=$percent
        printf '@progress %d\n' "$percent"
      fi
    fi
  done || {
    # The version of today can be the broken one: going on takes the newest. Not after a cut in the network.
    if online; then touch "$target/nix/nihility-refresh"; else die download "the connection did not come back"; fi
    die build "the system could not be built"
  }
}

# A cut in the network must not stop an installation of one hour: it waits, and the try does not count.
retry() {
  local try=1
  until "$@"; do
    if ! online; then
      wait_online || return 1
      continue
    fi
    info "Try $try of 3 failed."
    [ "$try" -lt 3 ] || return 1
    try=$((try + 1))
    sleep 10
  done
}

online() { curl -sfo /dev/null --max-time 8 https://cache.nixos.org/nix-cache-info; }

wait_online() {
  local try
  info "The connection is gone, waiting for it for 20 minutes at most."
  echo "@waiting network"
  for try in {1..120}; do
    sleep "${NIHILITY_WAIT:-10}"
    if online; then
      echo "@waiting"
      info "The connection is back."
      return
    fi
  done
  echo "@waiting"
  info "No connection after ${try} tries."
  return 1
}

# After a failure the empty space is given back, for a second try. Only the partitions with the two new ids.
remove_partitions() {
  local numbers
  mapfile -t numbers < <(lsblk -nro PARTN,PARTUUID "$disk" 2> /dev/null |
    awk -v boot="${boot_id:-none}" -v root="${root_id:-none}" '$2 == boot || $2 == root { print "--delete=" $1 }')
  [ "${#numbers[@]}" -eq 0 ] || sgdisk "${numbers[@]}" "$disk" > /dev/null || true
  partprobe "$disk" 2> /dev/null || true
}

cleanup() {
  local status=$?
  trap - EXIT
  if [ "${mounted:-false}" = true ]; then
    sync
    umount -R "$target" 2> /dev/null || umount -Rl "$target" 2> /dev/null || true
  fi
  [ -z "${awake:-}" ] || kill "$awake" 2> /dev/null || true
  if [ "$status" -ne 0 ]; then
    # With a note, the partitions stay: the installation can go on from there.
    if [ "${noted:-false}" = true ]; then printf '@unfinished %s\n' "$(lsblk -dnro PARTUUID "$root_dev")"; elif [ "$mode" = beside ]; then remove_partitions; fi
  fi
  if [ -n "${work:-}" ]; then
    # The system that gets smaller can still be mounted in there: nothing is removed through it.
    umount -l "$work/other" 2> /dev/null || true
    umount -l "$work/boot" 2> /dev/null || true
    rm -rf --one-file-system "$work" || true
  fi
  exit "$status"
}

# The Wi-Fi that was typed on the USB drive also works at the first start. Its files are only for root.
keep_wifi() {
  local file folder=$target/etc/NetworkManager/system-connections
  for file in /etc/NetworkManager/system-connections/*.nmconnection; do
    if ! grep -qs '^type=wifi$' "$file" || grep -q '^mode=ap$' "$file"; then continue; fi
    install -d -m 700 "$folder"
    # Without the name of the live user, and for any Wi-Fi card.
    (umask 077 && sed '/^permissions=/d; /^interface-name=/d; /^timestamp=/d' "$file" > "$folder/${file##*/}")
  done
}

# Everything that both ways to install need: the password, a folder to work in, a computer that does not sleep.
begin() {
  IFS= read -r password || true
  [ "${#password}" -ge 1 ] || die answers "a password is needed"
  [ -d /sys/firmware/efi ] || [ "$disk_kind" = loop ] || die uefi "this computer did not start in UEFI mode"
  mounted=false
  work=$(mktemp -d)
  trap cleanup EXIT
  trap 'exit 130' INT TERM HUP
  # Each package is really on the disk before Nix counts it: after a power cut, the ones it has are whole.
  export NIX_CONFIG="${NIX_CONFIG:-}"$'\n'"fsync-store-paths = true"
  if [ "$disk_kind" = disk ]; then
    systemd-inhibit --what=shutdown:sleep:idle:handle-lid-switch --who=NihilityOS --why="NihilityOS is being installed" sleep infinity > /dev/null 2>&1 < /dev/null &
    awake=$!
  fi
}

run() {
  local password home folder before bare=false own
  begin
  plan
  prepare_disk

  step config
  home=$target/home/$(answer .username)
  # Hidden: Nihility Center takes care of it. A ~/NixOS in a /home that was kept is not touched.
  folder=$home/.local/share/nihilityos
  # A /home that was kept can already have a configuration.
  [ ! -e "$folder" ] || mv "$folder" "$folder.before-$(date +%Y-%m-%d-%H%M%S)"
  own=("$(created "$folder")")
  before=$(stat -c %u "$home" 2> /dev/null || true)
  if [ "$(answer .preset)" = minimal ] && [ ! -e "$home/.config/umbriel" ]; then
    bare=true
    own+=("$(created "$home/.config/umbriel")")
  fi
  if [ "$(answer .shell)" = dms ] && [ "$(answer .preset)" != complete ] && [ ! -e "$home/.config/dms" ]; then
    own+=("$(created "$home/.config/dms")")
    mkdir -p "$home/.config/dms"
    touch "$home/.config/dms/.firstlaunch"
  fi
  write_config "$folder"
  nixos-generate-config --root "$target" --show-hardware-config > "$folder/hardware-configuration.nix"
  write_note
  install_system
}

# The disk is ready and the configuration is written: what was downloaded is still there.
resume() {
  local password home folder before bare own note=""
  find_note "$1"
  begin
  answers=$work/answers.json
  jq .answers <<< "$note" > "$answers"
  check_answers
  root_dev=$(readlink -f "$part/$1")
  boot_dev=$(readlink -f "$part/$(jq -r .boot <<< "$note")")
  home_dev=$(jq -r .home <<< "$note")
  [ -z "$home_dev" ] || home_dev=$(readlink -f "$part/$home_dev")
  old_boot=$(jq -r .oldBoot <<< "$note")
  before=$(jq -r .before <<< "$note")
  bare=$(jq -r .bare <<< "$note")
  step config
  noted=true
  mount_target
  home=$target/home/$(answer .username)
  folder=$home/.local/share/nihilityos
  [ -e "$folder/hardware-configuration.nix" ] || die disk-changed "the configuration of this installation is not there any more"
  mapfile -t own < <(jq -r '.own[]' <<< "$note" | sed "s|^|$target|")
  if [ -e "$target/nix/nihility-refresh" ]; then
    retry nix flake update --flake "path:$folder" || die download "NihilityOS could not be downloaded"
    rm "$target/nix/nihility-refresh"
  fi
  install_system
}

# Only one welcome window at the first start: Nihility Hello. DMS opens two of its own, its tour and its news.
# Not in a /home that was kept: there these files are the ones of the person.
quiet_dms() {
  local dir=$home/.config/dms version
  [ "$(answer .shell)" = dms ] || return 0
  if [ "$(answer .preset)" = complete ]; then
    dir=$folder/config/dms
    touch "$dir/.firstlaunch"
  fi
  [ -O "$dir/.firstlaunch" ] || return 0
  version=$(cat "$target$1"/share/quickshell/dms/VERSION 2> /dev/null || true)
  [[ ! $version =~ ^v?([0-9]+\.[0-9]+) ]] || touch "$dir/.changelog-${BASH_REMATCH[1]}"
}

put_system() {
  nixos-install --root "$target" --system "$system" --no-root-passwd --no-channel-copy "$@" || die system "the system could not be installed"
}

install_system() {
  local username hostname system number owner
  username=$(answer .username)
  hostname=$(answer .hostname)
  fresh_kernel "path:$folder" "nixosConfigurations.\"$hostname\".config"
  build "path:$folder#nixosConfigurations.\"$hostname\".config.system.build.toplevel"
  system=$(readlink "$work/system")
  [ -n "$system" ] || die build "the system could not be built"

  step system
  # windows-boot reads the Windows disks from inside the new system, where drivers can't be loaded.
  modprobe ntfs3 2> /dev/null || true
  put_system --no-bootloader

  step finish
  rm -rf "$target/nix/installer-cache"
  printf '%s:%s\n' "$username" "$password" | nixos-enter --root "$target" -c /nix/var/nix/profiles/system/sw/bin/chpasswd || die password "the password could not be set"
  git -C "$folder" init --quiet --initial-branch=main
  git -C "$folder" add --all
  # The settings of that small desktop belong to the person: a copy, nothing to undo when it is removed.
  if "$bare"; then write_bare "$home/.config/umbriel"; fi
  quiet_dms "$(nix path-info --store "$target" --recursive "$system" | grep -m 1 -E -- '-dms-shell-[0-9][^/]*$' || true)"
  keep_wifi
  owner=$(awk -F: -v name="$username" '$1 == name { print $3 ":" $4 }' "$target/etc/passwd")
  # A kept home that is already theirs stays as it is: containers have files of other users in it.
  if [ "$before" = "${owner%:*}" ]; then chown -R "$owner" "${own[@]}"; else chown -R "${owner:?}" "$home"; fi

  # Last: until here the disk does not start, so a cut never leaves a system without its password.
  put_system

  # The firmware needs a line of its own, the disk can already have the one of Windows.
  if [ "$disk_kind" = disk ]; then
    boot_dev=$(readlink -f "$boot_dev")
    number=$(lsblk -dnro PARTN "$boot_dev")
    [ -z "$old_boot" ] || forget_boot "$old_boot"
    efibootmgr --quiet --create --disk "$(disk_of "$boot_dev")" --part "$number" --label NihilityOS \
      --loader '\EFI\systemd\systemd-bootx64.efi' || info "@warning boot-entry"
  fi
  rm -f "$target/nix/$note_file"
  step "done"
}

# ---- Demo ---- #
detect_demo() {
  detect_disks() {
    jq -n --argjson gb "$gib" '[
      { path: "/dev/demo1", size: (1000 * $gb), model: "Demo SSD 1 TB", windows: true, linux: false, free: (240 * $gb),
        parts: [
          { path: "/dev/demo1p1", size: ($gb / 10 | floor), type: "vfat", label: "SYSTEM" },
          { path: "/dev/demo1p2", size: (760 * $gb), type: "ntfs", label: "Windows" }
        ] },
      { path: "/dev/demo2", size: (500 * $gb), model: "Demo HDD 500 GB", transport: "sata", spinning: true, windows: false, linux: true, free: 0,
        parts: [
          { path: "/dev/demo2p1", size: $gb, type: "vfat", label: "BOOT" },
          { path: "/dev/demo2p2", size: (120 * $gb), type: "btrfs", label: "Old system" },
          { path: "/dev/demo2p3", size: (379 * $gb), type: "ext4", label: "Fedora" }
        ] },
      { path: "/dev/demo3", size: (250 * $gb), model: "Demo SSD 250 GB", transport: "sata", windows: false, linux: false, free: 0, parts: [] }
    ] | map(. + { id: .path, transport: (.transport // "nvme"), spinning: (.spinning // false), removable: false, table: "gpt", used: false } | .parts |= map(. + { id: .path, used: false }))'
  }
  # NIHILITY_DEMO: what to show besides, as "unfinished risks fail".
  detect | jq --arg show "${NIHILITY_DEMO:-}" '.uefi = true | .battery = null | .secureBoot = false | .hiddenDisks = 0 | .virtual = false | .unfinished = null
    | if $show | contains("risks") then .battery = 34 | .secureBoot = true | .hiddenDisks = 1 | .virtual = true | .memory = 4 * 1073741824 else . end
    | if $show | contains("unfinished") then .unfinished = { id: "demo", path: "/dev/demo1p3", mode: "beside", username: "yuna", hostname: "NihilityOS", preset: "custom", shell: "noctalia" } else . end'
}

room_demo() {
  jq -n --arg disk "$1" --argjson gb "$gib" '
    { "/dev/demo1": { part: { path: "/dev/demo1p2", id: "/dev/demo1p2", label: "Windows", type: "ntfs", size: (760 * $gb), keep: (310 * $gb), after: (240 * $gb) }, total: (1000 * $gb), most: (690 * $gb) },
      "/dev/demo2": { part: { path: "/dev/demo2p3", id: "/dev/demo2p3", label: "Fedora", type: "ext4", size: (379 * $gb), keep: (90 * $gb), after: 0 }, total: (379 * $gb), most: (289 * $gb) } }[$disk]
    // { part: null, total: 0, most: 0 } | . + { least: (60 * $gb), problem: "", systems: ({
      "/dev/demo1": [{ path: "/dev/demo1p2", label: "Windows", type: "ntfs", size: (760 * $gb), filled: (300 * $gb), since: 0 }],
      "/dev/demo2": [
        { path: "/dev/demo2p2", label: "Old system", type: "btrfs", size: (120 * $gb), filled: (74 * $gb), since: 1709900000 },
        { path: "/dev/demo2p3", label: "Fedora", type: "ext4", size: (379 * $gb), filled: (85 * $gb), since: 1790000000 }]
    }[$disk] // [] | map(. + { id: .path, boot: null, used: false })) }'
}

# The configuration is really written, in a temporary folder. The disk and the installation are pretended.
demo() {
  local folder percent name
  folder=$(mktemp -d)
  # shellcheck disable=SC2064
  trap "rm -rf '$folder'" EXIT
  step disk
  info "Demo: no disk is touched."
  sleep 1
  step config
  write_config "$folder"
  sed 's/^/  /' "$folder/vars.nix"
  sleep 1
  step prepare
  sleep 2
  step download
  printf '@size %d\n' $((19 * gib / 10))
  for percent in {1..99..2}; do
    if [[ $percent = 61 && ${NIHILITY_DEMO:-} == *fail* ]]; then
      info "error: unable to download 'https://cache.nixos.org/': Could not resolve hostname"
      echo "@unfinished demo"
      die download "the sources could not be downloaded"
    elif [[ $percent = 31 && ${NIHILITY_DEMO:-} == *cut* ]]; then
      echo "@waiting network"
      sleep 6
      echo "@waiting"
    fi
    info "Demo: package $percent of 99"
    printf '@progress %d\n' "$percent"
    sleep "${NIHILITY_DEMO_SPEED:-0.25}"
  done
  for name in system finish; do
    step "$name"
    sleep 1
  done
  step "done"
}

# ---- Start ---- #
# Real disks are only for the live system. NIHILITY_TEST is the opposite: only files used as disks.
disk_kind=disk
min_size=${NIHILITY_MIN_SIZE:-60}
if [ -n "${NIHILITY_TEST:-}" ]; then
  disk_kind=loop
fi

command=${1:-}
answers=${2:-}
case $command in
  detect) detect ;;
  detect-demo) detect_demo ;;
  room) room "$answers" ;;
  room-demo) room_demo "$answers" ;;
  demo)
    check_answers
    demo
    ;;
  resume-demo)
    answers=$(mktemp)
    echo '{ "username": "yuna", "hostname": "NihilityOS", "timeZone": "Europe/Paris", "locale": "fr_FR.UTF-8", "keyboard": "fr", "preset": "custom", "shell": "noctalia", "cpu": "amd", "gpu": [], "profile": "desktop" }' > "$answers"
    demo
    ;;
  forget-demo) ;;
  config)
    check_answers
    write_config "${3:?}"
    ;;
  plan)
    check_answers
    check_disk
    plan
    show_plan
    ;;
  run)
    [ "$EUID" -eq 0 ] || die root "this must run as root"
    [ -e /etc/nihility-live ] || [ "$disk_kind" = loop ] || die live "this only runs from the NihilityOS USB drive"
    check_answers
    check_disk
    run
    ;;
  resume | forget)
    [ "$EUID" -eq 0 ] || die root "this must run as root"
    [ -e /etc/nihility-live ] || [ "$disk_kind" = loop ] || die live "this only runs from the NihilityOS USB drive"
    "$command" "$answers"
    ;;
  *)
    sed -n '3,11s/^# \{0,1\}//p' "$0" >&2
    exit 2
    ;;
esac
