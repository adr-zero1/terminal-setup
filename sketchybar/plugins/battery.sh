#!/bin/bash
source "$CONFIG_DIR/colors.sh"
info=$(pmset -g batt)
level=$(echo "$info" | grep -Eo '[0-9]+%' | head -1 | tr -d '%')
[ -z "$level" ] && exit 0
color=$GREEN
if echo "$info" | grep -q 'AC Power'; then icon=
elif [ "$level" -ge 80 ]; then icon=
elif [ "$level" -ge 55 ]; then icon=
elif [ "$level" -ge 30 ]; then icon=
elif [ "$level" -ge 15 ]; then icon=
else icon=; color=$RED; fi
sketchybar --set "$NAME" icon="$icon" icon.color=$color label.color=$color label="$level%"
