# Changes the shell in the configuration: "nihilityos-shell noctalia". The next rebuild uses it.
# Nihility Customisation runs it for its DMS / Noctalia switch, then builds.
shell=${1:-}
folder=${2:-$HOME/$CONFIG_DIR}
vars=$folder/vars.nix

case $shell in
  dms) own=(dms dankcal dfiles) ;;
  noctalia) own=(noctalia) ;;
  *)
    echo "usage: nihilityos-shell dms|noctalia [folder]" >&2
    exit 2
    ;;
esac

line='^([[:space:]]*shell[[:space:]]*=[[:space:]]*)"(dms|noctalia)"[[:space:]]*;'
if [ "$(grep -cE "$line" "$vars")" != 1 ]; then
  echo "nihilityos-shell: $vars has no line shell = \"dms\"; or shell = \"noctalia\";" >&2
  exit 1
fi

# ---- Settings ---- #
# The installer only copied the ones of the first shell. What is already there belongs to the person: it stays.
add() {
  [ -e "$SETTINGS/$1" ] && [ ! -e "$folder/config/$1" ] || return 0
  mkdir -p "$(dirname "$folder/config/$1")"
  # In two steps, so a copy that was cut is never taken for a finished one.
  rm -rf "$folder/config/$1.new"
  cp -rT --no-preserve=mode,ownership "$SETTINGS/$1" "$folder/config/$1.new"
  mv -T "$folder/config/$1.new" "$folder/config/$1"
}

if [ -d "$folder/config/umbriel" ]; then
  for name in "${own[@]}" matugen "umbriel/shells/$shell.toml" "qtengine/$shell.json"; do
    add "$name"
  done
fi
if [ -d "$folder/config/umbriel-starter" ]; then
  add "umbriel-starter/shells/$shell.toml"
fi

# A configuration in git: Nix only sees the files that git knows.
if git -C "$folder" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
  git -C "$folder" add -N -- config
fi

# ---- Choice ---- #
sed -i -E "s/$line/\\1\"$shell\";/" "$vars"
