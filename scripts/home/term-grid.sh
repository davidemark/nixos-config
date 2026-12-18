#!/usr/bin/env bash
# Opens four foot terminals in a 2x2 grid on the current niri workspace: two columns of 50% width side by
# side, two terminals stacked in each. The new columns go to the right of the focused one. Focus ends on the
# top left terminal. Bound to Mod+Shift+Return (modules/home/niri.nix).
set -u
JQ='@jq@'
NIRI=(niri msg)

count() { "${NIRI[@]}" --json windows | "$JQ" 'length'; }

# Starts a foot and waits until niri reports one more window (up to 5 seconds), not a fixed sleep.
open_term() {
  local before now i
  before=$(count) || return 1
  "${NIRI[@]}" action spawn -- foot
  for i in $(seq 1 100); do
    now=$(count) || return 1
    [ "$now" -gt "$before" ] && return 0
    sleep 0.05
  done
  echo "term-grid: the terminal did not open in time" >&2
  return 1
}

open_term || exit 1                        # column 1, top
open_term || exit 1                        # column 2 ...
"${NIRI[@]}" action consume-or-expel-window-left   # ... pulled under the first one
open_term || exit 1                        # new column 2, top
open_term || exit 1                        # column 3 ...
"${NIRI[@]}" action consume-or-expel-window-left   # ... pulled under the third one
"${NIRI[@]}" action set-column-width 50%   # right column (focused)
"${NIRI[@]}" action focus-column-left
"${NIRI[@]}" action set-column-width 50%   # left column
"${NIRI[@]}" action focus-window-top
