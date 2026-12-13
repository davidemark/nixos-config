{ config, pkgs, ... }:

{
  imports = [
    ../../modules/home/base.nix
    ../../modules/home/neovim.nix
    ../../modules/home/c-dev.nix
    ../../modules/home/kafka-dev.nix
    ../../modules/home/java-lsp.nix
    ../../modules/home/vscode.nix
    ../../modules/home/niri.nix
    ../../modules/home/waybar.nix
    ../../modules/home/waybar-style.nix
  ];

  # BenQ EX2780Q on HDMI, run at 1080p by choice (native is 2560x1440). A mode the connected screen lacks is
  # ignored by niri. No scale here: 1.0 suits this 27 inch screen. Any other screen gets 1.25 at login
  # (scripts/home/external-screen-scale.py).
  my.niri.outputs = [
    "output \"HDMI-A-1\" {"
    "    mode \"1920x1080@60.000\""
    "}"
  ];

  home.file.".local/bin/external-screen-scale" = {
    executable = true;
    text = "#!${pkgs.python3}/bin/python3\n" + builtins.readFile ../../scripts/home/external-screen-scale.py;
  };
  my.niri.extraStartup = [ "spawn-sh-at-startup \"~/.local/bin/external-screen-scale\"" ];

  my.waybar.bluetooth = true;  # adapter hci0, system side in modules/common/bluetooth.nix
  my.waybar.wifiInterface = "wlp2s0";
  my.waybar.ethernetInterface = "enp1s0";
  # CPU sensor k10temp, chosen by device path (hwmonN numbers change at boot)
  my.waybar.temperatureHwmon = "/sys/devices/pci0000:00/0000:00:18.3/hwmon";

  # Fixed PC: cmatrix after 2 min idle, before the lock at 3
  my.idle.screensaver = true;
}
