#!/usr/bin/env bash
# Builds the packages that no public cache has, then sends them to ours. Run by GitHub, see .github/workflows/cache.yml.
#   CACHIX_NAME, CACHIX_AUTH_TOKEN   without them, it only says what is missing
set -euo pipefail

# ---- Other Caches ---- #
# The same as on the computers: what they have is downloaded, not built.
settings=$(nix eval --json .#nixosConfigurations.live.config.nix.settings \
  --apply 's: { caches = s.substituters; keys = s.trusted-public-keys; }')
mapfile -t caches < <(jq -r '.caches[]' <<< "$settings")
NIX_CONFIG="${NIX_CONFIG:-}
$(jq -r '"extra-substituters = \(.caches | join(" "))\nextra-trusted-public-keys = \(.keys | join(" "))"' <<< "$settings")"
export NIX_CONFIG

# ---- Missing Packages ---- #
list=$(nix eval --json .#lib.cache | jq -r '.[] | "\(.name)\t\(.drv)\t\(.out)"')

# Prints the package when no cache has it.
check() {
  local hash=${3#/nix/store/} cache
  for cache in $CACHES; do
    curl -sf --retry 3 -o /dev/null "${cache%/}/${hash%%-*}.narinfo" && return 0
  done
  echo "missing: $1" >&2
  echo "$2^*"
}
export -f check
export CACHES="${caches[*]}"

missing=$(tr '\t' '\n' <<< "$list" | xargs -d '\n' -n 3 -P 8 bash -c 'check "$@"' _)
mapfile -t missing < <(grep . <<< "$missing")

echo "${#missing[@]} packages to build"
if [ ${#missing[@]} -eq 0 ] || [ -z "${CACHIX_NAME:-}" ] || [ -z "${CACHIX_AUTH_TOKEN:-}" ]; then
  exit 0
fi

# ---- Build And Send ---- #
# What was built is sent even when one package fails.
code=0
built=$(nix build --keep-going --no-link --print-out-paths "${missing[@]}") || code=$?
if [ -z "$built" ]; then
  built=$(for one in "${missing[@]}"; do nix build --no-link --print-out-paths "$one" 2> /dev/null || true; done)
fi
[ -z "$built" ] || nix shell --inputs-from . nixpkgs#cachix -c cachix push "$CACHIX_NAME" <<< "$built"
exit "$code"
