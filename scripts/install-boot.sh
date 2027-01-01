# install-boot <folder with one installer per limit> <the arguments of the installer>
# Writes the start menu. When the boot partition is full, the oldest versions leave the menu until the new one fits:
# without this, a small partition (the one of Windows, often) makes every update fail one day.
folder=$1
shift

errors=$(mktemp)
trap 'rm -f "$errors"' EXIT

# What a full partition cut in the middle. NixOS stops at the first one, even with free space.
leftovers() {
  rm -f "$ESP"/loader/loader.tmp "$ESP"/loader/entries/*.tmp "$ESP"/EFI/nixos/*.tmp
}

for limit in $LIMITS; do
  leftovers
  code=0
  { "$folder/$limit" "$@" 2>&1 >&3 | tee "$errors" >&2; } 3>&1 || code=$?
  if [ "$code" -eq 0 ]; then
    exit 0
  fi
  # Another problem: fewer versions would not help.
  grep -qE 'No space left on device|Errno 28|"errno": 28\b' "$errors" || exit "$code"
  echo "install-boot: the boot partition has no room for $limit versions." >&2
done

leftovers
echo "install-boot: the boot partition is full. Nothing was removed from the system: free some space in it, then try again." >&2
exit 1
