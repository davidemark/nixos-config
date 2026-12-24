#!/usr/bin/env bash
# brightness: change or read the screen brightness. Used by the niri brightness keys (modules/home/niri.nix).
#   brightness up | down | get | set <percent> | device
# It picks the panel itself: the kernel marks each backlight as "raw" (the real hardware), "platform" or "firmware".
# Some laptops (the hp) have more than one backlight and only the raw one moves the screen, so raw wins, then platform,
# then firmware. A failure is written to the journal (journalctl --user -t brightness), so a dead key leaves a trace.
# BRIGHTNESS_DEVICE=<name> in the environment forces one device.

brightnessctl=@brightnessctl@

pick_device() {
  if [ -n "${BRIGHTNESS_DEVICE:-}" ]; then echo "$BRIGHTNESS_DEVICE"; return; fi
  for wanted in raw platform firmware; do
    for dir in /sys/class/backlight/*; do
      [ -e "$dir/type" ] || continue
      if [ "$(cat "$dir/type")" = "$wanted" ]; then basename "$dir"; return; fi
    done
  done
}

device=$(pick_device)
if [ -z "$device" ]; then
  echo "no backlight device found" | logger -t brightness
  echo "brightness: no backlight device found" >&2
  exit 1
fi

run() {
  if ! out=$("$brightnessctl" -d "$device" "$@" 2>&1); then
    echo "device $device, brightnessctl $*: $out" | logger -t brightness
    echo "$out" >&2
    exit 1
  fi
  echo "$out"
}

case ${1:-} in
  up) run -q set +5% ;;
  down) run -q set 5%- ;;
  set) run -q set "${2:?usage: brightness set <percent>}%" ;;
  get) line=$(run -m) || exit 1; echo "$line" | cut -d, -f4 ;;
  device) echo "$device" ;;
  *) echo "usage: brightness up|down|get|set <percent>|device" >&2; exit 2 ;;
esac
