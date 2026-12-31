usage="usage: config-backup <config folder> save|restore"
repo=${1:?$usage}
action=${2:?$usage}
backups=$repo/backups
keep=10

[ -f "$repo/flake.nix" ] || { echo "config-backup: no configuration in $repo" >&2; exit 1; }

# ---- List ---- #
# A backup is a folder with a .backup-date file, and a .backup-pin file when it is pinned.
# Prints "<date><tab><name>", oldest first.
list() {
  local file folder
  for file in "$backups"/*/.backup-date; do
    [ -f "$file" ] || continue
    folder=${file%/*}
    printf '%s\t%s\n' "$(< "$file")" "${folder##*/}"
  done | sort
}

pinned() {
  [ -e "$backups/$1/.backup-pin" ]
}

# ---- Save ---- #
# Copied under a temporary name first, so a stopped backup never looks complete.
save() {
  local date name number=2
  date=$(date '+%Y-%m-%d %H:%M:%S')
  name=${1:-${date//:/-}}

  mkdir -p "$backups"
  chmod 700 "$backups"
  rm -rf "$backups/.partial"
  mkdir "$backups/.partial"
  tar -C "$repo" --exclude=./.git --exclude=./backups --exclude='./result*' -cf - . \
    | tar -C "$backups/.partial" -xpf -
  echo "$date" > "$backups/.partial/.backup-date"

  # A name already used becomes "name (2)", nothing is overwritten.
  while [ -e "$backups/$name" ]; do
    name="${1:-${date//:/-}} ($number)"
    number=$((number + 1))
  done
  mv -T "$backups/.partial" "$backups/$name"
  echo "Configuration saved in $backups/$name"
}

# The folder gets this name, without the characters that a folder cannot have.
ask_name() {
  name=""
  [ -t 0 ] || return 0
  read -rep "Backup name (Enter for the date): " name
  name=${name//[[:cntrl:]]/}
  name=${name//\//-}
  name=${name:0:60}
  while [[ $name == [.[:space:]]* ]]; do name=${name:1}; done
  while [[ $name == *[[:space:]] ]]; do name=${name%?}; done
}

# Only the last backups stay. The pinned ones are never counted or removed.
clean() {
  local name
  list | cut -f2 | while read -r name; do
    pinned "$name" || printf '%s\n' "$name"
  done | head -n "-$keep" | while read -r name; do
    [ -z "$BACKUP_COPY" ] || rm -f "$BACKUP_COPY/$(archive "$name")"
    rm -rf "${backups:?}/${name:?}"
  done
}

# ---- Second Disk ---- #
# One archive per backup, its name works on every disk, NTFS included.
archive() {
  local date
  date=$(< "$backups/$1/.backup-date")
  date=${date//:/-}
  # A backup without a name is already called by its date.
  echo "$date ${1#"$date"}.tar.zst" | sed "s/  */ /g; s/ \.tar/.tar/" | tr '\\:*?"<>|' '-'
}

# Copies the backups that the second disk does not have yet, without ever stopping an update.
copy_out() {
  local disk=${BACKUP_COPY%/*} name file
  [ -n "$BACKUP_COPY" ] || return 0

  # An unplugged disk leaves an empty folder that belongs to the system disk.
  if [ ! -d "$disk" ] || [ "$(stat -c %d "$disk")" = "$(stat -c %d /)" ] \
    || [ "$(stat -c %d "$disk")" = "$(stat -c %d "$repo")" ]; then
    echo "Not copied: no other disk on $disk. The next backup will try again."
    return 0
  fi

  list | cut -f2 | while read -r name; do
    file=$BACKUP_COPY/$(archive "$name")
    [ ! -e "$file" ] || continue
    if mkdir -p "$BACKUP_COPY" && tar -C "$backups/$name" -cf - . | zstd -q > "$BACKUP_COPY/.partial" \
      && mv "$BACKUP_COPY/.partial" "$file"; then
      echo "Copied to $file"
    else
      rm -f "$BACKUP_COPY/.partial"
      echo "Not copied: cannot write in $BACKUP_COPY."
      break
    fi
  done
}

# ---- Menu ---- #
# Prints "<name><tab><text of the menu>", newest first.
entries() {
  local name
  list | sort -r | cut -f2 | while read -r name; do
    if pinned "$name"; then
      printf '%s\t🖈 %s\n' "$name" "$name"
    else
      printf '%s\t  %s\n' "$name" "$name"
    fi
  done
}

toggle_pin() {
  if pinned "$1"; then
    rm -f "$backups/$1/.backup-pin"
  else
    touch "$backups/$1/.backup-pin"
  fi
}

# Right side of the menu: the files that would change, then the details at the bottom.
preview() {
  local date files room status="Not pinned"
  date=$(< "$backups/$1/.backup-date")
  ! pinned "$1" || status="🖈 Pinned, never cleaned"
  room=$((${FZF_PREVIEW_LINES:-24} - 5))
  [ "$room" -ge 2 ] || room=2

  mapfile -t files < <(copy_back "$1" --dry-run --out-format='%n')
  [ "${#files[@]}" -gt 0 ] || files=("Same as the current configuration")
  if [ "${#files[@]}" -gt "$room" ]; then
    files=("${files[@]:0:room-1}" "... and $((${#files[@]} - room + 1)) more")
  fi

  printf '%s\n' "${files[@]}"
  printf '%*s' "$((room - ${#files[@]} + 1))" "" | tr ' ' '\n'
  # The day is written in the language of the system.
  printf '%s\n' "$1" "$(date -d "$date" '+%A %-d %B %Y, %H:%M')"
  printf '%s' "$status"
}

menu() {
  local self
  self=$(printf '%q ' "$0" "$repo")
  entries | fzf --delimiter='\t' --with-nth=2 --no-sort --layout=reverse --height=60% --border \
    --prompt='Backup > ' --header='Enter: restore  Space: pin  Esc: cancel' \
    --with-shell='bash -c' --preview="$self preview {1}" --preview-label=' Files that change ' \
    --bind="space:execute-silent($self pin {1})+reload-sync($self entries)+refresh-preview" \
    | cut -f1
}

# ---- Restore ---- #
# Makes the configuration identical to the backup. Git and the backups stay.
copy_back() {
  rsync -rlpc --delete --exclude=/.git --exclude=/backups --exclude='/result*' \
    --exclude='/.backup-*' "${@:2}" "$backups/$1/" "$repo/"
}

restore() {
  local name
  [ -n "$(list)" ] || { echo "No backup yet, create one with: save"; return; }
  name=$(menu) || true
  [ -n "$name" ] || { echo "Nothing changed."; return; }

  # The current configuration is saved first, so a restore can be undone.
  save before-restore
  copy_back "$name"
  # A flake only sees the files that git knows.
  [ ! -e "$repo/.git" ] || git -C "$repo" add -AN
  clean
  copy_out
  echo "Restored $name. Run rb to apply it."
}

# ---- Actions ---- #
# The menu itself uses entries, pin and preview.
case $action in
  save)
    ask_name
    save "$name"
    clean
    copy_out
    ;;
  restore) restore ;;
  entries) entries ;;
  pin) toggle_pin "$3" ;;
  preview) preview "$3" ;;
  *) echo "$usage" >&2; exit 1 ;;
esac
