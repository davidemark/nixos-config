{ config, pkgs, ... }:

{
  imports = [
    ../../modules/home/base.nix
    ../../modules/home/neovim.nix
    ../../modules/home/kafka-dev.nix
    ../../modules/home/java-lsp.nix
    ../../modules/home/vscode.nix
    ../../modules/home/niri.nix
    ../../modules/home/waybar.nix
    ../../modules/home/waybar-style.nix
  ];

  # BenQ EX2780Q on HDMI, run at 1080p by choice (native is 2560x1440). A mode the connected screen lacks is
  # ignored by niri. No scale: 1.0 suits this 27 inch screen. For a temporary screen (a TV) use, until restart,
  # `niri msg output HDMI-A-1 scale 1.5`.
  my.niri.outputs = [
    "output \"HDMI-A-1\" {"
    "    mode \"1920x1080@60.000\""
    "}"
  ];

  my.waybar.bluetooth = true;  # adapter hci0, system side in modules/common/bluetooth.nix
  my.waybar.wifiInterface = "wlp2s0";
  my.waybar.ethernetInterface = "enp1s0";
  # CPU sensor k10temp, chosen by device path (hwmonN numbers change at boot)
  my.waybar.temperatureHwmon = "/sys/devices/pci0000:00/0000:00:18.3/hwmon";
}
