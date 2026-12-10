#!/usr/bin/env bash
# Turns the Bluetooth adapter on or off and shows the new state. Off also rfkill-blocks it, so the
# waybar icon (which follows the adapter) shows it as off.
powered() { timeout 3 bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; }

if powered; then
  timeout 5 bluetoothctl power off >/dev/null 2>&1
  rfkill block bluetooth
  sleep 0.5
else
  rfkill unblock bluetooth
  # after the unblock the adapter needs a moment before it accepts "power on"
  for _ in 1 2 3 4 5 6; do
    sleep 0.5
    timeout 5 bluetoothctl power on >/dev/null 2>&1
    powered && break
  done
fi

if powered; then state="󰂯 on"; else state="󰂲 off"; fi

exec @notify_send@ -a bluetooth -t 3000 \
  -h string:x-canonical-private-synchronous:bluetooth "Bluetooth" "$state"
