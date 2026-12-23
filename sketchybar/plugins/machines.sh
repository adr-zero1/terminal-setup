#!/bin/bash
list="$HOME/.config/sketchybar/state/machines"
: > "$list"
for vm in "$HOME"/*.utm "$HOME"/{Downloads,Documents,Desktop,Parallels}/*.{utm,pvm}; do
  [ -d "$vm" ] || continue
  case "$vm" in
    *.utm)
      name=$(plutil -extract Information.Name raw "$vm/config.plist" 2>/dev/null) || continue
      memory=$(plutil -extract System.MemorySize raw "$vm/config.plist" 2>/dev/null)
      echo "UTM|$name|${memory:-0}|$vm" >> "$list" ;;
    *.pvm)
      name=$(basename "$vm" .pvm)
      memory=$(sed -n 's/.*<RAM>\([0-9]*\)<.*/\1/p' "$vm/config.pvs" 2>/dev/null | head -1)
      echo "Parallels|$name|${memory:-0}|$vm" >> "$list" ;;
  esac
done
cat "$list"
