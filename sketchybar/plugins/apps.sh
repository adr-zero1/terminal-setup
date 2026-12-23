#!/bin/bash
MAX=12
seen="$CONFIG_DIR/state/apps"
front=$(lsappinfo info -only bundleID "$(lsappinfo front)" | sed -n 's/.*="\([^"]*\)".*/\1/p')
open=$(lsappinfo list | awk '
  /bundleID=/ { split($0, a, "\""); id = a[2] }
  /type="Foreground"/ { if (id != "" && !(id in done)) { done[id] = 1; print id } id = "" }')
[ -n "$open" ] || exit 0
now="$front $open"
[ "$SENDER" != "forced" ] && [ "$now" = "$(cat "$seen" 2>/dev/null)" ] && exit 0
args=()
i=0
while read -r id; do
  [ $i -lt $MAX ] || break
  i=$((i + 1))
  picture="$HOME/CyberDock/icons/$id.png"; scale=0.09
  [ -f "$picture" ] || { picture="app.$id"; scale=0.72; }
  color=0x00000000
  [ "$id" = "$front" ] && color=0x407aa2f7
  args+=(--set "app.$i" drawing=on background.image="$picture" background.image.scale=$scale background.color=$color click_script="open -b $id")
done <<< "$open"
while [ $i -lt $MAX ]; do i=$((i + 1)); args+=(--set "app.$i" drawing=off); done
sketchybar "${args[@]}" && printf '%s' "$now" > "$seen"
