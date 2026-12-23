#!/bin/bash
[ "$SENDER" = "spotify_change" ] || exit 0
state=$(echo "$INFO" | plutil -extract "Player State" raw -o - - 2>/dev/null)
if [ "$state" = "Playing" ]; then
  track=$(echo "$INFO" | plutil -extract Name raw -o - - 2>/dev/null)
  artist=$(echo "$INFO" | plutil -extract Artist raw -o - - 2>/dev/null)
  sketchybar --set "$NAME" drawing=on label="$track - $artist"
else
  sketchybar --set "$NAME" drawing=off
fi
