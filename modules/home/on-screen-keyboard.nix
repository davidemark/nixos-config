# On-screen keyboard for the hp tablet (wvkbd, mobile layout), started on request through ~/.local/bin/on-screen-keyboard.
# - the tablet-mode switch of niri (SW_TABLET_MODE, device gpio-keys) shows it on detach and hides it on attach;
# - Mod+Y shows/hides it, Mod+Shift+Y switches between a tall and a low keyboard (the script restarts wvkbd,
#   because it cannot change height while running). No edge swipe and no long press, on purpose.
# - on detach the bar starts too (it is off at login), because its touch buttons are the only way to open a terminal.
#   The check is "pgrep waybar" without -x on purpose: NixOS runs waybar as ".waybar-wrapped", so an exact name match
#   never finds it and every detach opened one more bar (seen on the hp, 2026-12-24).
# wvkbd has no key that hides itself (its keyboard key only switches layers): hide it with Mod+Y or by attaching the keyboard.
{ pkgs, ... }:

{
  home.file.".local/bin/on-screen-keyboard" = {
    executable = true;
    source = pkgs.replaceVars ../../scripts/home/on-screen-keyboard.sh {
      wvkbd = "${pkgs.wvkbd}/bin/wvkbd-mobintl";
      pkill = "${pkgs.procps}/bin/pkill";
      pgrep = "${pkgs.procps}/bin/pgrep";
    };
  };

  my.niri = {
    extraBinds = [
      "Mod+Y { spawn \"sh\" \"-c\" \"~/.local/bin/on-screen-keyboard toggle\"; }"
      "Mod+Shift+Y { spawn \"sh\" \"-c\" \"~/.local/bin/on-screen-keyboard size\"; }"
    ];
    extraConfig = [
      "switch-events {"
      "    tablet-mode-on { spawn \"sh\" \"-c\" \"~/.local/bin/on-screen-keyboard show; pgrep waybar >/dev/null || exec waybar\"; }"
      "    tablet-mode-off { spawn \"sh\" \"-c\" \"~/.local/bin/on-screen-keyboard hide\"; }"
      "}"
    ];
  };
}
