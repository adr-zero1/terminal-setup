#!/bin/bash
[ "$SENDER" = "front_app_switched" ] && [ "$INFO" != "panel" ] && sketchybar --set "$NAME" label="$INFO"
exit 0
