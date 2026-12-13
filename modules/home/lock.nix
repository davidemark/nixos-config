# swaylock look and what happens when idle (swayidle).
{ config, lib, pkgs, ... }:
let
  cfg = config.my.idle;
  lockCommand = "${pkgs.swaylock}/bin/swaylock -f";
  screensaver = pkgs.replaceVars ../../scripts/home/screensaver.sh {
    foot = "${pkgs.foot}/bin/foot";
    cmatrix = "${pkgs.cmatrix}/bin/cmatrix";
    pgrep = "${pkgs.procps}/bin/pgrep";
  };
  runScreensaver = "${pkgs.bash}/bin/bash ${screensaver}";
  # Lock first, then close the screensaver, so the desktop never shows in between
  lockNow = if cfg.screensaver then "${lockCommand}; ${runScreensaver} stop" else lockCommand;
  # swayidle's PATH holds only bash: a bare "niri" is not found there
  niri = "/run/current-system/sw/bin/niri";
  suspendOnBattery = pkgs.writeShellScript "suspend-on-battery" (builtins.readFile ../../scripts/home/suspend-on-battery.sh);
in
{
  options.my.idle.suspendOnBattery = lib.mkEnableOption "suspend after 5 minutes idle, only while on battery (laptops)";
  options.my.idle.screensaver = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "cmatrix screensaver after 2 minutes idle, before the lock at 3 (every PC; a host turns it off with false).";
  };

  config = {
    # also usable by hand from a terminal
    home.packages = lib.optional cfg.screensaver pkgs.cmatrix;

    programs.swaylock = {
      enable = true;
      settings = {
        color = "303446";
        font = "JetBrainsMono Nerd Font";
        indicator-radius = 100;
        indicator-thickness = 7;
        ring-color = "8caaee";
        ring-ver-color = "a6d189";
        ring-wrong-color = "e78284";
        inside-color = "303446";
        inside-ver-color = "303446";
        inside-wrong-color = "303446";
        key-hl-color = "c6d0f5";
        text-color = "c6d0f5";
        text-ver-color = "a6d189";
        text-wrong-color = "e78284";
        show-failed-attempts = true;
      };
    };

    # Idle: lock after 3 min, monitors off after 4 (niri wakes them on input). With my.idle.screensaver (on by default,
    # every PC) a screensaver starts first, after 2 min. swayidle honours the Wayland
    # idle-inhibit protocol, so a video in Brave or a call in the browser keeps the screen on. Lid close and suspend:
    # logind's default is suspend (also on mains power) and before-sleep locks first; the t480 ignores the lid. Idle suspend only with
    # my.idle.suspendOnBattery (t480): after 5 min, on battery, never while plugged in.
    services.swayidle = {
      enable = true;
      timeouts = lib.optional cfg.screensaver {
        timeout = 120;
        command = "${runScreensaver} start";
        resumeCommand = "${runScreensaver} stop";
      } ++ [
        {
          timeout = 180;
          command = lockNow;
        }
        {
          timeout = 240;
          command = "${niri} msg action power-off-monitors";
        }
      ] ++ lib.optional cfg.suspendOnBattery {
        # The script checks the power state when the timeout fires: plugged in means no suspend, whatever the
        # state was before. It does not retry until the next activity (plugging in later never suspends).
        # The lock (180 s) has fired by now, and before-sleep locks again.
        timeout = 300;
        command = "${suspendOnBattery}";
      };
      events = {
        before-sleep = lockNow;
        # `loginctl lock-session` (and anything that asks logind to lock) locks the same way
        lock = lockNow;
        after-resume = "${niri} msg action power-on-monitors";
      };
    };
  };
}
