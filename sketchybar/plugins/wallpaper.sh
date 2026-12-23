#!/bin/bash
if [ "$1" = "click" ]; then
  if [ "$BUTTON" = "right" ]; then what=info; else what=motion; fi
  exec "$HOME/.config/sketchybar/bin/panel" "$what"
fi
case "$SENDER" in
  mouse.entered) sketchybar --animate sin 8 --set "$NAME" background.color=0x40ff7f8f; exit 0 ;;
  mouse.exited) sketchybar --animate sin 8 --set "$NAME" background.color=0x00000000; exit 0 ;;
esac
image=paused
if pgrep -xq CyberWallpaper && [ "$(defaults read local.cyberwallpaper moving 2>/dev/null)" = "1" ]; then image=moving; fi
sketchybar --set "$NAME" background.image="$HOME/.config/sketchybar/icons/$image.png"
