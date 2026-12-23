#!/bin/bash
used=$(vm_stat | awk -v total="$(sysctl -n hw.memsize)" '
  /page size of/ { size = $8 }
  /Anonymous pages/ { a = $3 }
  /Pages purgeable/ { p = $3 }
  /Pages wired down/ { w = $4 }
  /occupied by compressor/ { c = $5 }
  END { printf "%.0f", (a - p + w + c) * size / total * 100 }')
[ -n "$used" ] && sketchybar --set "$NAME" label="$used%"
