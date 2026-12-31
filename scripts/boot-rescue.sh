# The two sides of modules/system/boot-rescue.nix:
#   boot-rescue check    says that this start went well, or fails
#   boot-rescue report   writes in /run that the computer went back to an older version
#   boot-rescue retry    gives another chance to the versions that did not start
entries=${ENTRIES:-/boot/loader/entries}
profiles=${PROFILES:-/nix/var/nix/profiles}

# ---- Check ---- #
# The login screen or the desktop is there, and the same one 10 seconds later.
session() {
  # A computer with only a text console.
  if [ "$(systemctl show display-manager.service -p LoadState --value)" != loaded ]; then
    systemctl is-active getty.target | grep -x active || true
    return
  fi
  loginctl list-sessions --json=short 2> /dev/null \
    | jq -r '[.[] | select(.seat == "seat0" and (.class | test("^(greeter|user)"))) | .session] | sort | join(" ")' || true
}

check() {
  local before='' now same=0 end=$((SECONDS + ${CHECK_FOR:-240}))
  while [ "$SECONDS" -lt "$end" ]; do
    now=$(session)
    if [ -n "$now" ] && [ "$now" = "$before" ]; then same=$((same + 1)); else same=0; fi
    [ "$same" -lt 5 ] || return 0
    before=$now
    sleep 2
  done
  echo "boot-rescue: no login screen, this start does not count as a good one" >&2
  return 1
}

# ---- Report ---- #
# systemd-boot counts in the names: "nixos-<hash>+<tries left>-<failed>.conf". With 0 left, it takes another version.
failed() {
  local file
  for file in "$entries"/nixos-*+0-*.conf; do
    [ ! -f "$file" ] || echo "$file"
  done
}

report() {
  local link booted='' number file newest=0 since
  rm -f /run/nihilityos/boot-rescue
  for link in "$profiles"/system-*-link; do
    if [ "$(readlink -f "$link")" = "$(readlink -f "${BOOTED:-/run/booted-system}")" ]; then
      booted=${link##*/system-}
      booted=${booted%-link}
    fi
  done
  [ -n "$booted" ] || return 0

  # Only a version newer than this one: someone may also have chosen an old one by hand.
  while IFS= read -r file; do
    number=$(sed -n 's/^version \([0-9][0-9]*\)$/\1/p' "$file")
    if [ -n "$number" ] && [ "$number" -gt "$booted" ] && [ "$number" -gt "$newest" ]; then
      newest=$number
      since=$(stat -c %Y "$file")
    fi
  done < <(failed)
  [ "$newest" -gt 0 ] || return 0

  mkdir -p /run/nihilityos
  echo "$newest $booted $since" > /run/nihilityos/boot-rescue
  echo "boot-rescue: version $newest did not start, back to version $booted"
}

# ---- Retry ---- #
retry() {
  local file
  while IFS= read -r file; do
    # A new date: if it fails again, that is told again.
    touch "$file"
    mv -T "$file" "${file%+0-*}+${TRIES:?}.conf"
    echo "One more chance: $(sed -n 's/^title //p' "${file%+0-*}+$TRIES.conf")"
  done < <(failed)
  sync "$entries"
}

case ${1:-} in
  check | report | retry) "$1" ;;
  *) echo "usage: boot-rescue check|report|retry" >&2; exit 2 ;;
esac
