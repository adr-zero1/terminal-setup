#!/bin/bash
case "$SENDER" in
  mouse.entered) color=$1 ;;
  mouse.exited) color=0x00000000 ;;
  *) exit 0 ;;
esac
sketchybar --animate sin 8 --set "$NAME" background.color="$color"
