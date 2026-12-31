config="$HOME_DIR/$CONFIG_DIR/config"

# ---- Edit ---- #
# edit <file> <sed options>: writes the file only when something changes.
edit() {
  local file="$config/$1" tmp
  shift
  [ -f "$file" ] || return 0

  tmp=$(mktemp "$file.tmp.XXXXXX")
  if sed -E "$@" "$file" > "$tmp" && ! cmp -s "$file" "$tmp"; then
    chmod --reference="$file" "$tmp"
    mv "$tmp" "$file"
  else
    rm -f "$tmp"
  fi
}

# ---- Home Folder ---- #
# /home/<someone>/ becomes the home of the current user.
for file in \
  dfiles/bookmarks.json \
  dms/plugin_settings.json \
  dms/settings.json \
  dsearch/config.toml \
  qtengine/dms.json \
  qtengine/noctalia.json
do
  edit "$file" \
    -e "s|/home/[^/\"'[:space:]]+/|$HOME_DIR/|g" \
    -e "s|\"/home/[^/\"'[:space:]]+\"|\"$HOME_DIR\"|g"
done

# ---- Bookmarks ---- #
# The home bookmark shows the user name.
edit dfiles/bookmarks.json \
  -e "\|\"path\": \"$HOME_DIR\",|{n;s|\"label\": \"[^\"]*\"|\"label\": \"$USER_NAME\"|;}"
