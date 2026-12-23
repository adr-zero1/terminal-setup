#!/bin/bash
dev=$(route -n get default 2>/dev/null | awk '/interface:/ {print $2}')
if [ -z "$dev" ]; then sketchybar --set "$NAME" label=offline; exit 0; fi
now=$(netstat -ibn -I "$dev" | awk '/Link/ {print $(NF-4); exit}')
file="${TMPDIR:-/tmp/}sketchybar_net"
read -r old stamp 2>/dev/null < "$file"
time=$(date +%s)
echo "$now $time" > "$file"
[ -z "$old" ] && exit 0
span=$((time - stamp)); [ "$span" -lt 1 ] && span=1
rate=$(( (now - old) / span / 1024 )); [ "$rate" -lt 0 ] && rate=0
if [ "$rate" -ge 1024 ]; then label=$(awk -v r="$rate" 'BEGIN {printf "%.1f MB/s", r/1024}'); else label="$rate KB/s"; fi
sketchybar --set "$NAME" label="$label"
