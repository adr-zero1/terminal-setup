#!/bin/bash
case "$SENDER" in
  mouse.scrolled)
    delta="${SCROLL_DELTA:-0}"
    osascript -e "set volume output volume ((output volume of (get volume settings)) + ($delta * 2))" ;;
esac
state=$(osascript -e 'set s to get volume settings' -e '(output volume of s as text) & " " & (output muted of s as text)')
level=${state%% *}; muted=${state##* }
case "$level" in ''|*[!0-9]*) exit 0 ;; esac
[ "$muted" = "true" ] && level=0
if [ "$level" -eq 0 ]; then icon=
elif [ "$level" -lt 50 ]; then icon=
else icon=; fi
sketchybar --set volume icon="$icon" label="$level%"
