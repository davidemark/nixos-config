#!/usr/bin/env bash
# suspend-on-battery: suspend only if the laptop is on battery RIGHT NOW. Run by swayidle when the idle timeout fires,
# so the power state is read at that moment, not when the timeout was set up. Plugged in (or unknown) = do nothing.
# Reads every supply under /sys/class/power_supply, so it does not depend on the adapter name (AC, ADP1, USB-C).
# POWER_SUPPLY_DIR and SUSPEND_CMD can be overridden for tests.
dir=${POWER_SUPPLY_DIR:-/sys/class/power_supply}
suspend=${SUSPEND_CMD:-/run/current-system/sw/bin/systemctl suspend}

discharging=0
for s in "$dir"/*; do
  [ -r "$s/type" ] || continue
  case $(<"$s/type") in
    Mains|USB*)  # adapter or USB-C charger
      [ "$(cat "$s/online" 2>/dev/null)" = 1 ] && exit 0 ;;
    Battery)
      case $(cat "$s/status" 2>/dev/null) in
        Discharging) discharging=1 ;;
        Charging|Full|"Not charging") exit 0 ;;  # a battery that is not discharging means power is connected
      esac ;;
  esac
done

[ "$discharging" = 1 ] && exec $suspend
exit 0
