#!/bin/bash
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
base="$HOME/.config/sketchybar"
file="$base/state/timer"
state=idle phase=work end=0 left=0 done=0 day=- length=1500
[ -f "$file" ] && read -r state phase end left done day length < "$file"
before="$state $phase $end $left $done $day $length"
now=$(date +%s)
today=$(date +%F)
[ "$day" = "$today" ] || { day=$today; done=0; }

say() {
  "$base/bin/panel" toast "$1" "$2" "$3" >/dev/null 2>&1 &
  afplay /System/Library/Sounds/Glass.aiff >/dev/null 2>&1 &
}

case "$1" in
  start)
    if [ "$state" = pause ]; then end=$((now + left)); else phase=work; end=$((now + length)); fi
    state=run ;;
  pause) [ "$state" = run ] && { left=$((end - now)); state=pause; } ;;
  toggle) if [ "$state" = run ]; then exec "$0" pause; else exec "$0" start; fi ;;
  reset) state=idle; phase=work; end=0; left=0 ;;
  length) [ "$state" = idle ] && length=$2 ;;
esac

if [ "$state" = run ] && [ "$now" -ge "$end" ]; then
  if [ "$phase" = work ]; then
    done=$((done + 1)); phase=break; end=$((now + length / 5))
    say cup.and.saucer.fill "Time for a break" "Session $done finished. Rest for $((length / 300)) minutes."
  else
    state=idle; phase=work; end=0; left=0
    say book.fill "Break is over" "Start the next session when you are ready."
  fi
fi

after="$state $phase $end $left $done $day $length"
if [ "$after" != "$before" ]; then echo "$after" > "$file.new" && mv "$file.new" "$file"; fi

if [ "$state" = idle ]; then
  sketchybar --set timer drawing=off update_freq=0
else
  [ "$state" = run ] && left=$((end - now))
  if [ "$phase" = work ]; then color=0xffffc48a; else color=0xff9ece6a; fi
  [ "$state" = pause ] && color=0xff565f89
  sketchybar --set timer drawing=on update_freq=1 icon.color=$color label.color=$color label="$(printf '%02d:%02d' $((left / 60)) $((left % 60)))"
fi
