#!/bin/bash
if [ "$BUTTON" = "right" ]; then
  exec "$HOME/.config/sketchybar/plugins/timer.sh" toggle
fi
exec "$HOME/.config/sketchybar/bin/panel" study
