#!/bin/bash
running=$(lsappinfo list | grep -o 'bundleID="[^"]*"')
args=()
while read -r name bundle; do
  if echo "$running" | grep -qF "\"$bundle\""; then state=on; else state=off; fi
  args+=(--set "tray.$name" drawing=$state)
done <<LIST
ollama com.electron.ollama
amethyst com.amethyst.Amethyst
vpn com.atrix.rusvpn
dragon local.firedragon.pet
cockatiel local.cockatiel.pet
LIST
sketchybar "${args[@]}"
