{ config, pkgs, ... }:

{
  imports = [
    ../../modules/home/base.nix
    ../../modules/home/neovim.nix
    ../../modules/home/c-dev.nix
    ../../modules/home/niri.nix
    ../../modules/home/waybar.nix
    ../../modules/home/waybar-style.nix
  ];

  # No clangd on the hp for now: clang-tools is about 2 GiB and the eMMC has little room (decision pending).
  my.c.clangd = false;

  my.niri.touchpad = true;

  # The hp keyboard (HID 04f3:074d) sends F6, F7 and F8 instead of the XF86 audio keys when Shift is held, so the
  # shared Shift+XF86Audio* microphone bindings never fire here. Mic keys for the hp only:
  #   Shift+F6 = mute/unmute, Shift+F7 = +5%, Shift+F8 = -5% (F7 up and F8 down is DEDUCED from the order in which
  #   the keys were pressed, not certain: if the test shows them swapped, swap the two lines).
  my.niri.audioFallbackKeys = [
    "// hp: microphone keys, because Shift+mute and Shift+volume arrive as F6, F7 and F8"
    "Shift+F6 allow-when-locked=true { spawn \"sh\" \"-c\" \"wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle\"; }"
    "Shift+F7 allow-when-locked=true { spawn \"sh\" \"-c\" \"wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%+ -l 1.0\"; }"
    "Shift+F8 allow-when-locked=true { spawn \"sh\" \"-c\" \"wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%-\"; }"
  ];

  # Interfaces not verified yet: one generic network module; temperature left off until checked
  my.waybar = {
    backlight = true;
    microphone = true;
    bluetooth = true;
    battery = true;
  };
}