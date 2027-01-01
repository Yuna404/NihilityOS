# Downloads the next version of NihilityOS and builds its small files, without installing anything.
#   prepare-update <folder of the configuration> <name of the computer>
folder=$1
computer=$2
ready=${XDG_STATE_HOME:-$HOME/.local/state}/nihilityos/next-version

# ---- Choice ---- #
# Without it, the disk gets its place back at the next cleanup.
choice=${XDG_CONFIG_HOME:-$HOME/.config}/nihilityos/updates
chosen() { [ "$(cat "$choice" 2> /dev/null || true)" = advance ]; }
if ! chosen; then
  rm -f "$ready"
  exit 0
fi

# The configuration changed since, most often because it was installed: what was prepared is old.
if [ -L "$ready" ] && [ "$(stat -c %Y "$folder/flake.lock")" -ge "$(stat -c %Y "$ready")" ]; then
  rm -f "$ready"
fi

# ---- Good Moment ---- #
metered() { nmcli -t -f GENERAL.METERED device show 2> /dev/null | grep -q ':yes'; }
room() { [ "$(df --output=avail -B1G /nix/store | tail -n 1)" -ge "${PREPARE_ROOM:-30}" ]; }
busy() { playing || metered || ! systemd-ac-power; }

if busy || ! room; then
  echo "not now: a game, a limited connection, the battery or a full disk"
  exit 0
fi

# ---- New Version ---- #
# The address of an input, as written in the file flake.lock.
address() {
  SOURCE=$(jq -c .original <<< "$1") nix eval --impure --raw \
    --expr 'builtins.flakeRefToString (builtins.fromJSON (builtins.getEnv "SOURCE"))'
}
# The kernel in a lock file, from the name of NihilityOS in it.
kernel() { jq -c --arg os "$1" '.nodes[.nodes[$os].inputs["nix-cachyos-kernel"] // ""] // {}'; }

lock=$(< "$folder/flake.lock")
os=$(jq -r '.nodes[.root].inputs.nihilityos' <<< "$lock")
source=$(jq -c --arg os "$os" '.nodes[$os]' <<< "$lock")
nihilityos=$(address "$source")
newest=$(nix flake metadata --refresh --json "$nihilityos")

if [ "$(jq -r .locked.narHash <<< "$newest")" = "$(jq -r .locked.narHash <<< "$source")" ]; then
  # Installed: the disk does not need to keep it twice.
  rm -f "$ready"
  exit 0
fi

# A computer with a newer kernel than NihilityOS does not go back: Nihility Center takes the newest one too.
inputs=(--override-input nihilityos "$nihilityos")
mine=$(kernel "$os" <<< "$lock")
theirs=$(jq .locks <<< "$newest" | kernel "$(jq -r .locks.root <<< "$newest")")
if [ "$(jq '.locked.lastModified // 0' <<< "$mine")" -gt "$(jq '.locked.lastModified // 0' <<< "$theirs")" ]; then
  inputs+=(--override-input nihilityos/nix-cachyos-kernel "$(address "$mine")")
fi

# ---- Download ---- #
# The configuration does not change: the new version is only named here. What is done stays done after a stop.
mkdir -p "$(dirname "$ready")"
nix build "$folder#nixosConfigurations.\"$computer\".config.system.build.toplevel" \
  "${inputs[@]}" --no-write-lock-file --out-link "$ready" &
work=$!
while kill -0 "$work" 2> /dev/null; do
  if busy || ! chosen; then
    echo "a game, the battery, a limited connection or another choice: it stops here"
    kill "$work" 2> /dev/null || true
    wait "$work" || true
    chosen || rm -f "$ready"
    exit 0
  fi
  sleep "${PREPARE_WAIT:-5}"
done
wait "$work"
