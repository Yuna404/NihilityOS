# Runs at each activation, and does something only when the shell is not the one of the last time.
config=$HOME/$CONFIG_DIR/config
state=${XDG_STATE_HOME:-$HOME/.local/state}/nihilityos/shell
before=$(cat "$state" 2> /dev/null || true)
[ "$before" != "$SHELL_NAME" ] || exit 0

# ---- File Manager ---- #
# Each shell has its own: Dux Files with DMS, Luciole with Noctalia. Another one, chosen by the person, stays.
dux=dev.duxlabs.files.desktop
luciole=dev.noctalia.luciole.desktop
# swap <file> <sed options>
swap() {
  [ ! -f "$config/$1" ] || sed -i -E "${@:2}" "$config/$1"
}

if [ "$SHELL_NAME" = noctalia ]; then
  swap mimeapps.list "s/${dux//./\\.}/$luciole/g"
  # The computers installed before Luciole.
  swap umbriel/shells/noctalia.toml 's/"spawn dfiles open"/"spawn luciole"/'
  if ! grep -qs '"luciole"' "$config/noctalia/templates.toml"; then
    swap noctalia/templates.toml 's/^builtin_ids = \[$/&\n  "luciole",/'
  fi
elif [ -n "$before" ]; then
  swap mimeapps.list "s/${luciole//./\\.}/$dux/g"
fi

# ---- Qt Theme ---- #
# This file is a copy that belongs to one shell: each one finds its own again.
qt=${XDG_CONFIG_HOME:-$HOME/.config}/qtengine/config.json
icons=$(sed -nE 's/.*"iconTheme"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' "$qt" 2> /dev/null | head -n 1 | sed -E 's/-(dms|nihility)-[0-9a-f]{8}$//' || true)
if [ -n "$before" ] && { [ -e "$qt.$SHELL_NAME" ] || [ -e "$config/qtengine/$SHELL_NAME.json" ]; }; then
  [ ! -e "$qt" ] || mv -T "$qt" "$qt.$before"
  [ ! -e "$qt.$SHELL_NAME" ] || mv -T "$qt.$SHELL_NAME" "$qt"
fi

# ---- Folders ---- #
# The icons chosen with one shell stay with the other. Dux Icons are drawn by DMS, only it has them.
use_icons() {
  [ ! -f "$1" ] || sed -i -E "s/(\"$2\"[[:space:]]*:[[:space:]]*\")[^\"]*\"/\1$icons\"/" "$1"
}
if [ -n "$before" ] && [[ $icons =~ ^[A-Za-z0-9._+\ -]+$ ]] && [ "$icons" != dux-icons ]; then
  if [ -e "$qt" ]; then use_icons "$qt" iconTheme; else use_icons "$config/qtengine/$SHELL_NAME.json" iconTheme; fi
  [ "$SHELL_NAME" != dms ] || use_icons "$config/dms/settings.json" iconThemeDark
fi

mkdir -p "${state%/*}"
echo "$SHELL_NAME" > "$state"
