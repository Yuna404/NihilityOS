# The performance profile only while a game runs, for the people who chose it in Nihility Gaming.
# Without that choice, this stops at once and the computer keeps the profile it has.
choice=${XDG_CONFIG_HOME:-$HOME/.config}/nihilityos/performance
chosen() { [ "$(cat "$choice" 2> /dev/null || true)" = game ]; }

# Every game of Proton or Wine has a wineserver, and Steam starts the others with "reaper SteamLaunch".
playing() {
  pgrep -u "$UID" '^\.?wineserver' > /dev/null || pgrep -u "$UID" -f '^[^ ]*/reaper SteamLaunch' > /dev/null
}

chosen || exit 0
now=
while chosen; do
  if playing; then wanted=performance; else wanted=balanced; fi
  # Only at a change: a profile that the person picks by hand stays until the next one.
  if [ "$wanted" != "$now" ] && powerprofilesctl set "$wanted"; then
    now=$wanted
  fi
  sleep "${GAME_PERFORMANCE_WAIT:-3}"
done

# Back to "always".
powerprofilesctl set performance
