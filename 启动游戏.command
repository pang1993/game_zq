#!/bin/zsh
cd "${0:A:h}" || exit 1
for engine in /Applications/Godot.app/Contents/MacOS/Godot "$HOME/Applications/Godot.app/Contents/MacOS/Godot" /opt/homebrew/bin/godot; do
  if [[ -x "$engine" ]]; then
    exec "$engine" --path "$PWD" -- --jingxiang
  fi
done
exec godot --path "$PWD" -- --jingxiang
