{ ... }:

{
  imports = [
    ../../modules/home/base.nix
    ../../modules/home/neovim.nix
    ../../modules/home/c-dev.nix
    ../../modules/home/niri.nix
    ../../modules/home/on-screen-keyboard.nix
    ../../modules/home/waybar.nix
    ../../modules/home/waybar-style.nix
  ];

  # clangd is on here too (the default of c-dev.nix): DavideMark chose it on 2026-12-13, the eMMC has about 14 GB
  # free after nix-clean. Note: clang-tools is ~2 GiB on disk and clangd is heavy on the 1.8 GB of RAM; if nvim
  # gets slow or the hp swaps, set my.c.clangd = false here.

  my.niri.touchpad = true;

  # The hp keyboard (HID 04f3:074d) sends F6, F7 and F8 instead of the XF86 audio keys when Shift is held, so the
  # shared Shift+XF86Audio* microphone bindings never fire here. Mic keys for the hp only. Confirmed on the hp
  # (2026-12-13): the mute key sends F6, volume down F7, volume up F8.
  my.niri.audioFallbackKeys = [
    "// hp: microphone keys, because Shift+mute and Shift+volume arrive as F6, F7 and F8"
    "Shift+F6 allow-when-locked=true { spawn \"sh\" \"-c\" \"wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle\"; }"
    "Shift+F7 allow-when-locked=true { spawn \"sh\" \"-c\" \"wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%-\"; }"
    "Shift+F8 allow-when-locked=true { spawn \"sh\" \"-c\" \"wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%+ -l 1.0\"; }"
  ];

  # Network interfaces and the CPU temperature sensor are not read on the hp yet: the bar uses one generic network module and no temperature
  my.waybar = {
    backlight = true;
    microphone = true;
    bluetooth = true;
    battery = true;
    # detached (no keyboard) there is no Super key: terminal, grid, launcher and keyboard as buttons in the bar
    touchButtons = true;
  };
}