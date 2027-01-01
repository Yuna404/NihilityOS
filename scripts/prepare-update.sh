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

# ---- Good Moment ---- #
metered() { nmcli -t -f GENERAL.METERED device show 2> /dev/null | grep -q ':yes'; }
room() { [ "$(df --output=avail -B1G /nix/store | tail -n 1)" -ge "${PREPARE_ROOM:-30}" ]; }

if playing || metered || ! room || ! systemd-ac-power; then
  echo "not now: a game, a limited connection, a full disk or the battery"
  exit 0
fi

# ---- New Version ---- #
source=$(jq -c '.nodes[.nodes[.root].inputs.nihilityos]' "$folder/flake.lock")
SOURCE=$(jq -c .original <<< "$source")
export SOURCE
address=$(nix eval --impure --raw --expr 'builtins.flakeRefToString (builtins.fromJSON (builtins.getEnv "SOURCE"))')
newest=$(nix flake metadata --refresh --json "$address" | jq -r .locked.narHash)

if [ "$newest" = "$(jq -r .locked.narHash <<< "$source")" ]; then
  # Installed: the disk does not need to keep it twice.
  rm -f "$ready"
  exit 0
fi

# ---- Download ---- #
# The configuration does not change: the new version is only named here. What is done stays done after a stop.
mkdir -p "$(dirname "$ready")"
nix build "$folder#nixosConfigurations.\"$computer\".config.system.build.toplevel" \
  --override-input nihilityos "$address" --no-write-lock-file --out-link "$ready" &
work=$!
while kill -0 "$work" 2> /dev/null; do
  if playing || ! chosen; then
    echo "a game starts, or the choice changed: it stops here"
    kill "$work" 2> /dev/null || true
    wait "$work" || true
    chosen || rm -f "$ready"
    exit 0
  fi
  sleep "${PREPARE_WAIT:-5}"
done
wait "$work"
