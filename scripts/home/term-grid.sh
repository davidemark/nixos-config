#!/usr/bin/env bash
# term-grid <layout>: opens foot terminals in two 50% columns on the current niri workspace.
#   2x2  four terminals, two stacked in each column   (Mod+Shift+Return)
#   1+2  three terminals, one in the left column and two stacked in the right one   (Mod+Ctrl+Return)
# The new columns go to the right of the focused one. Focus ends on the top left terminal.
set -u
JQ='@jq@'
NIRI=(niri msg)

case "${1:-2x2}" in
  2x2) cols=(2 2) ;;
  1+2) cols=(1 2) ;;
  *) echo "usage: term-grid 2x2|1+2" >&2; exit 2 ;;
esac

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

for n in "${cols[@]}"; do
  open_term || exit 1                                    # a new column
  for _ in $(seq 2 "$n"); do
    open_term || exit 1                                  # one more window, opened as a column on the right ...
    "${NIRI[@]}" action consume-or-expel-window-left     # ... pulled under the previous one
  done
done

# the focus is on the last column: set every column to 50%, walking left
for i in $(seq 1 "${#cols[@]}"); do
  "${NIRI[@]}" action set-column-width 50%
  [ "$i" -lt "${#cols[@]}" ] && "${NIRI[@]}" action focus-column-left
done
"${NIRI[@]}" action focus-window-top
