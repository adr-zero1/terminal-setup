#!/bin/bash
B="$CONFIG_DIR/bin/brightness"
case "$SENDER" in
  mouse.scrolled)
    delta="${SCROLL_DELTA:-0}"; delta=$((delta * 2))
    [ "$delta" -ge 0 ] && delta="+$delta"
    level=$("$B" "$delta") ;;
  *) level=$("$B") ;;
esac
if [ -z "$level" ]; then sketchybar --set bright drawing=off; exit 0; fi
sketchybar --set bright drawing=on label="$level%"
