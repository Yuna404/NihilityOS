#!/usr/bin/env bash
set -euo pipefail

# ---- Options ---- #
user_name="${USER:-$(id -un)}"
export PATH="$PATH:/etc/profiles/per-user/$user_name/bin"

print_theme=0
arg_color=""
for arg in "$@"; do
    if [ "$arg" = "--print-theme" ]; then
        print_theme=1
    elif [ -z "$arg_color" ]; then
        arg_color="$arg"
    fi
done

if ! command -v jq >/dev/null 2>&1; then
    echo "apply-ardia: jq not found on PATH" >&2
    exit 1
fi

# ---- Files ---- #
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
cache_home="${XDG_CACHE_HOME:-$HOME/.cache}"
gtk_colors="$config_home/gtk-3.0/dank-colors.css"
dms_colors="$cache_home/dms/dms-colors.json"
theme_file="$config_home/ardia/themes/matugen.json"
data_dir="$data_home/ardia-gpui"
sock="$data_dir/ArdiaControl.sock"
lock_file="$data_dir/ardia.lock"
session_file="$data_dir/session.json"

# ---- Colors ---- #
is_hex() {
    [[ "$1" =~ ^#[0-9a-fA-F]{6}$ ]]
}

hex_to_rgb_json() {
    local hex="$1"
    local r=$((16#${hex:1:2}))
    local g=$((16#${hex:3:2}))
    local b=$((16#${hex:5:2}))
    awk -v r="$r" -v g="$g" -v b="$b" \
        'BEGIN { printf "{\"r\":%.6f,\"g\":%.6f,\"b\":%.6f,\"a\":1.0}", r/255, g/255, b/255 }'
}

# Takes the first color found: argument, DMS, last theme, then GTK.
dark_hex=""
light_hex=""
if [ -n "$arg_color" ] && is_hex "$arg_color"; then
    dark_hex="$arg_color"
    light_hex="$arg_color"
else
    if [ -f "$dms_colors" ]; then
        dark_hex="$(jq -r '.colors.dark.surface_container_low // empty' "$dms_colors" 2>/dev/null || true)"
        light_hex="$(jq -r '.colors.light.surface_container_low // empty' "$dms_colors" 2>/dev/null || true)"
    fi
    if [ -z "$dark_hex" ] && [ -f "$theme_file" ]; then
        dark_hex="$(jq -r '.dark.panel // empty' "$theme_file" 2>/dev/null || true)"
    fi
    if [ -z "$dark_hex" ] && [ -f "$gtk_colors" ]; then
        dark_hex="$(sed -nE 's/^@define-color[[:space:]]+window_bg_color[[:space:]]+(#[0-9a-fA-F]{6});.*$/\1/p' "$gtk_colors" | head -n 1)"
    fi
    if [ -z "$light_hex" ] && [ -f "$theme_file" ]; then
        light_hex="$(jq -r '.light.panel // empty' "$theme_file" 2>/dev/null || true)"
    fi
    if [ -z "$light_hex" ]; then
        light_hex="$dark_hex"
    fi
fi

if ! is_hex "$dark_hex" || ! is_hex "$light_hex"; then
    echo "apply-ardia: no valid #rrggbb sidebar color found" >&2
    exit 1
fi

dark_rgb="$(hex_to_rgb_json "$dark_hex")"
light_rgb="$(hex_to_rgb_json "$light_hex")"

# ---- Theme ---- #
theme_json="$(jq -cn --argjson light "$light_rgb" --argjson dark "$dark_rgb" '{
    stops: [{color: $light, x: 0.5, y: 0.5}],
    intensity: 1.0,
    grain: 0.0,
    texture: "grain",
    translucency: 0.0,
    mode: "auto",
    dark: {
        stops: [{color: $dark, x: 0.5, y: 0.5}],
        intensity: 1.0,
        grain: 0.0,
        texture: "grain",
        translucency: 0.0
    }
}')"

if [ "$print_theme" -eq 1 ]; then
    printf '%s\n' "$theme_json"
    exit 0
fi

# ---- Ardia Is Open ---- #
# Changes the colors live.
if [ -S "$sock" ]; then
    if ! command -v ardia-cli >/dev/null 2>&1; then
        echo "apply-ardia: ardia-cli not found on PATH" >&2
        exit 1
    fi
    ids="$(ardia-cli call profiles.list --json --timeout 15 2>/dev/null | jq -r 'if type=="array" then .[].id else empty end' 2>/dev/null || true)"
    if [ -z "$ids" ]; then
        ids="default"
    fi
    while IFS= read -r id; do
        [ -n "$id" ] || continue
        ardia-cli call profiles.setLook --timeout 15 -p profile="$id" -p theme:="$theme_json"
    done <<< "$ids"
    exit 0
fi

# ---- Ardia Is Closed ---- #
# Writes the colors in the saved session, never while Ardia is running.
ardia_alive=0
if [ -f "$lock_file" ]; then
    lock_pid="$(tr -d '[:space:]' < "$lock_file" 2>/dev/null || true)"
    if [[ "$lock_pid" =~ ^[0-9]+$ ]] && kill -0 "$lock_pid" 2>/dev/null; then
        ardia_alive=1
    fi
fi

if [ "$ardia_alive" -eq 0 ] && [ -f "$session_file" ]; then
    tmp="$(mktemp "${session_file}.tmp.XXXXXX")"
    trap 'rm -f -- "$tmp"' EXIT
    jq --argjson theme "$theme_json" '
        .profiles |= with_entries(
            .value.theme = $theme
            | .value.presetThemes = ((.value.presetThemes // {}) + {(.value.color // "plum"): $theme})
        )
    ' "$session_file" > "$tmp"
    chmod --reference="$session_file" "$tmp"
    jq -e '.profiles | type == "object"' "$tmp" >/dev/null
    if cmp -s "$session_file" "$tmp"; then
        rm -f -- "$tmp"
    else
        mv "$tmp" "$session_file"
    fi
    trap - EXIT
    exit 0
fi

# ---- Nothing To Do ---- #
# Ardia is starting, or was never opened.
echo "apply-ardia: Ardia running without control socket (or session.json missing); skipped" >&2
exit 0
