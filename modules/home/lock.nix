# swaylock lock screen look.
{ config, lib, pkgs, ... }:
let
  cfg = config.my.idle;
  suspendOnBattery = pkgs.writeShellScript "suspend-on-battery" (builtins.readFile ../../scripts/home/suspend-on-battery.sh);
in
{
  options.my.idle.suspendOnBattery = lib.mkEnableOption "suspend after 5 minutes idle, only while on battery (laptops)";

  config = {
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

    # Idle: lock after 5 min, monitors off after 10 (niri wakes them on input). swayidle honours the Wayland
    # idle-inhibit protocol, so a video in Brave or a call in the browser keeps the screen on. Lid close and suspend:
    # logind's default is suspend (also on mains power) and before-sleep locks first; the t480 ignores the lid. Idle suspend only with
    # my.idle.suspendOnBattery (t480): after 5 min, on battery, never while plugged in.
    services.swayidle = {
      enable = true;
      timeouts = [
        {
          timeout = 300;
          command = "${pkgs.swaylock}/bin/swaylock -f";
        }
        {
          timeout = 600;
          command = "niri msg action power-off-monitors";
        }
      ] ++ lib.optional cfg.suspendOnBattery {
        # The script checks the power state when the timeout fires: plugged in means no suspend, whatever the
        # state was before. It does not retry until the next activity (plugging in later never suspends).
        # Same 300 s as the lock: swaylock -f detaches only once it holds the lock, and before-sleep locks again.
        timeout = 300;
        command = "${suspendOnBattery}";
      };
      events = {
        before-sleep = "${pkgs.swaylock}/bin/swaylock -f";
        # `loginctl lock-session` (and anything that asks logind to lock) locks the same way
        lock = "${pkgs.swaylock}/bin/swaylock -f";
        after-resume = "niri msg action power-on-monitors";
      };
    };
  };
}
