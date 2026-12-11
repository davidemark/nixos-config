#!/usr/bin/env bash
# screensaver start|stop: cmatrix full screen in a foot window, run by swayidle (modules/home/lock.nix).
# It runs as a transient user unit, so "stop" kills foot and cmatrix together and nothing is left behind;
# "start" returns at once (swayidle -w waits for its commands).
systemctl=/run/current-system/sw/bin/systemctl

case $1 in
  start)
    # nothing to draw behind the lock screen
    @pgrep@ -x swaylock >/dev/null && exit 0
    $systemctl --user is-active --quiet screensaver.service && exit 0
    # No cmatrix -s: it also quits on the resize foot makes when going full screen, so it closed at once.
    # Any input is handled by the swayidle resume command.
    # Plain green on black instead of the theme colours: cmatrix paints some cells with the "black" of the
    # terminal (colour 0), which in the theme is grey-blue and showed as scattered rectangles.
    exec /run/current-system/sw/bin/systemd-run --user --quiet --collect --unit=screensaver \
      @foot@ --app-id=screensaver --fullscreen --term=xterm-256color \
      -o colors-dark.alpha=1.0 -o colors-dark.background=000000 -o pad=0x0 \
      -o colors-dark.regular0=000000 -o colors-dark.foreground=00cc00 \
      -o colors-dark.regular2=00cc00 -o colors-dark.bright2=00ff00 \
      -o colors-dark.regular7=ffffff -o colors-dark.bright7=ffffff \
      @cmatrix@ -b
    ;;
  stop)
    $systemctl --user stop screensaver.service 2>/dev/null
    exit 0
    ;;
  *)
    echo "usage: screensaver start|stop" >&2
    exit 2
    ;;
esac
