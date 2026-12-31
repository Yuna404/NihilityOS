# Leaves the computer alone until the downloads are over, then turns it off. The window is assets/good-night/window.qml.
#   good-night            the window
#   good-night --status   what is going on, one JSON line (what the window reads)
#   good-night --watch    the same, written again and again in $GOOD_NIGHT_STATUS
steam=${STEAM_DIR:-$HOME/.local/share/Steam}
every=${GOOD_NIGHT_EVERY:-5}
quiet=${GOOD_NIGHT_QUIET:-120}   # finished: nothing left to do for 2 minutes
stuck=${GOOD_NIGHT_STUCK:-1800}  # paused, disk full, no network: nothing moved for 30 minutes

# ---- Steam ---- #
# Every folder of games, on every disk.
libraries() {
  echo "$steam"
  sed -nE 's/^[[:space:]]*"path"[[:space:]]+"(.*)"[[:space:]]*$/\1/p' "$steam/steamapps/libraryfolders.vdf" 2> /dev/null || true
}

# The games that are not finished: "<bytes done><tab><bytes in all><tab><name>".
# StateFlags is a sum: 256, 1024 and all from 65536 mean that Steam works on it, or was paused in the middle.
# 2 alone is an update that Steam keeps for later: it is not waited for.
downloads() {
  local library
  libraries | sort -u | while IFS= read -r library; do
    cat "$library"/steamapps/appmanifest_*.acf 2> /dev/null || true
  done | awk -F'"' '
    function bit(n) { return int(flags / n) % 2 }
    function finish() {
      if (seen && (bit(256) || bit(1024) || flags >= 65536)) printf "%.0f\t%.0f\t%s\n", done, all, name
      seen = flags = done = all = 0; name = ""
    }
    /^"AppState"/ { finish(); seen = 1 }
    $2 == "name" && name == "" { name = $4 }
    $2 == "StateFlags" { flags = $4 + 0 }
    $2 == "BytesToDownload" { all = $4 + 0 }
    $2 == "BytesDownloaded" { done = $4 + 0 }
    END { finish() }'
}

# How much Steam has written on the disks. It only saves the numbers above from time to time.
written() {
  local pid total=0 bytes
  for pid in $(pgrep -u "$UID" -x steam || true); do
    bytes=$(awk '/^write_bytes/ { print $2 }' "/proc/$pid/io" 2> /dev/null || true)
    total=$((total + ${bytes:-0}))
  done
  echo "$total"
}

# ---- Other Work ---- #
# Turning off in the middle would lose something. Prints why.
busy() {
  if pgrep -x '[.]?(nh|nixos-rebuild.*|switch-to-conf.*|install-boot|nix|nix-env|nix-build)' > /dev/null \
    || pgrep -f '(^|/)flatpak( --[^ ]+)* (install|update|uninstall)' > /dev/null; then
    echo system
  elif pgrep -u "$UID" -f '(^|/)(legendary|gogdl|nile)( .*)? (install|update|download|repair|import)( |$)' > /dev/null; then
    echo games
  elif pgrep -u "$UID" '^\.?wineserver' > /dev/null || pgrep -u "$UID" -f '^[^ ]*/reaper SteamLaunch' > /dev/null; then
    echo playing
  fi
}

# ---- Status ---- #
# state: "nothing" (not one download seen yet), "working", "last" (checks that it is really over), "over".
# why: what it waits for, or why it stops waiting.
seen=0 moved=$(date +%s) before='' idle=
status() {
  local list now written_now state why got all count name
  list=$(downloads)
  now=$(date +%s)
  written_now=$(written)
  why=$(busy)

  # Steam was restarted: its count starts again.
  [ "$written_now" -ge "$((${before%%|*} + 0))" ] || before=
  # Less than 20 MB since the last time is only the logs of Steam.
  if [ -z "$before" ] || [ "${list}" != "${before#*|}" ] || [ $((written_now - ${before%%|*})) -gt 20000000 ]; then
    moved=$now
    before="$written_now|$list"
  fi
  count=$(grep -c . <<< "$list" || true)
  read -r got all < <(awk -F'\t' '{ done += $1; all += $2 } END { printf "%.0f %.0f\n", done, all }' <<< "$list")
  # The one that moves: started and not finished, or else the first.
  name=$(awk -F'\t' '$1 > 0 && $1 < $2 { print $3; found = 1; exit } NR == 1 { first = $3 } END { if (!found) print first }' <<< "$list")

  if [ -n "$why" ]; then
    # A game that runs is no reason to turn off later.
    [ "$why" = playing ] || seen=1
    state=working idle='' moved=$now
  elif [ "$count" -gt 0 ] && [ $((now - moved)) -lt "$stuck" ]; then
    seen=1 state=working idle=''
  elif [ "$seen" = 0 ]; then
    state=nothing
  else
    [ "$count" = 0 ] || why=stuck
    idle=${idle:-$now}
    if [ "$why" = stuck ] || [ $((now - idle)) -ge "$quiet" ]; then state=over; else state=last; fi
  fi
  jq -nc --arg state "$state" --arg why "$why" --arg name "$name" \
    --argjson got "$got" --argjson all "$all" --argjson count "$count" '$ARGS.named'
}

watch() {
  while true; do
    status > "$GOOD_NIGHT_STATUS.new"
    mv -T "$GOOD_NIGHT_STATUS.new" "$GOOD_NIGHT_STATUS"
    sleep "$every"
  done
}

case ${1:-} in
  --status) status; exit ;;
  --watch) watch ;;
  '') ;;
  *) echo "usage: good-night [--status|--watch]" >&2; exit 2 ;;
esac

# ---- Window ---- #
# One at a time. The shells can turn the screen off, but not put the computer to sleep before the end.
folder=${XDG_RUNTIME_DIR:?}/nihilityos
mkdir -p "$folder"
exec 9> "$folder/good-night.lock"
flock -n 9 || exit 0

export GOOD_NIGHT_STATUS=$folder/good-night.json
rm -f "$GOOD_NIGHT_STATUS"
"$0" --watch 9>&- &
watcher=$!
trap 'kill "$watcher" 2> /dev/null || true' EXIT

# Its answer: 10 turn off, 11 sleep, anything else stay on.
code=0
awake=(systemd-inhibit --what=sleep --who=Nihility --why=Downloads --mode=block)
"${awake[@]}" true || awake=()
QML_XHR_ALLOW_FILE_READ=1 "${awake[@]}" qml "$WINDOW" -- "$FRAMES" "$GOOD_NIGHT_STATUS" 9>&- || code=$?

# Without -i: an app that asks to wait is respected.
case $code in
  10) systemctl poweroff ;;
  11) systemctl suspend ;;
esac
