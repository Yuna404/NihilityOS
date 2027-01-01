# Every game of Proton or Wine has a wineserver, and Steam starts the others with "reaper SteamLaunch".
playing() {
  pgrep -u "$UID" '^\.?wineserver' > /dev/null || pgrep -u "$UID" -f '^[^ ]*/reaper SteamLaunch' > /dev/null
}

