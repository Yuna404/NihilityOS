link="$HOME/.config/mimeapps.list"
saved="$HOME/$CONFIG_DIR/config/mimeapps.list"

# A link means that the app wrote in the right file, there is nothing to do.
while [ ! -L "$link" ] && [ -s "$link" ]; do
  # The file is taken first, so a change made at the same time is kept for the next turn.
  mv -T "$link" "$link.saving"
  ln -s "$saved" "$link" 2> /dev/null || true
  cat "$link.saving" > "$saved"
  rm "$link.saving"
  sleep 0.3
done
