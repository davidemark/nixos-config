#!/usr/bin/env bash
# on-screen-keyboard: on-screen keyboard (wvkbd, mobile layout) for the hp tablet. Used by niri (modules/home/on-screen-keyboard.nix).
#   on-screen-keyboard show | hide | toggle | size | status
# "size" switches between a tall and a low keyboard (the low one leaves more screen). wvkbd cannot change its
# height while it runs, so "size" restarts it. Visibility and size are remembered in $XDG_RUNTIME_DIR/on-screen-keyboard.
# wvkbd signals (man wvkbd): SIGUSR2 shows, SIGUSR1 hides, SIGRTMIN toggles. A signal sent before it has set
# up its handlers would kill it, so a keyboard that is not running is started visible, never signalled.

# Heights in pixels: -H for portrait, -L for landscape (wvkbd defaults: 250 and 120). To be tuned on the hp.
HIGH_H=420 HIGH_L=300
LOW_H=250 LOW_L=180

wvkbd=@wvkbd@
pkill=@pkill@
pgrep=@pgrep@
name=wvkbd-mobintl

state=${XDG_RUNTIME_DIR:-/tmp}/on-screen-keyboard
mkdir -p "$state"
size=$(cat "$state/size" 2>/dev/null); [ "$size" = low ] || size=high
visible=$(cat "$state/visible" 2>/dev/null); [ "$visible" = 1 ] || visible=0

running() { "$pgrep" -x "$name" >/dev/null; }
start() {
  if [ "$size" = low ]; then h=$LOW_H l=$LOW_L; else h=$HIGH_H l=$HIGH_L; fi
  setsid -f "$wvkbd" -H "$h" -L "$l" >/dev/null 2>&1
  echo 1 > "$state/visible"
}
show() { if running; then "$pkill" -USR2 -x "$name"; echo 1 > "$state/visible"; else start; fi; }
hide() { running && "$pkill" -USR1 -x "$name"; echo 0 > "$state/visible"; }

case ${1:-} in
  show) show ;;
  hide) hide ;;
  toggle) if running && [ "$visible" = 1 ]; then hide; else show; fi ;;
  size)
    if [ "$size" = high ]; then size=low; else size=high; fi
    echo "$size" > "$state/size"
    if running; then
      "$pkill" -x "$name"
      for _ in 1 2 3 4 5 6 7 8 9 10; do running || break; sleep 0.1; done
      # restart only if it was on screen; otherwise the next "show" starts it at the new size
      if [ "$visible" = 1 ]; then start; fi
    fi ;;
  status) echo "size=$size visible=$visible running=$(running && echo yes || echo no)" ;;
  *) echo "usage: on-screen-keyboard show|hide|toggle|size|status" >&2; exit 2 ;;
esac
