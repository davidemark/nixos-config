{ config, pkgs, ... }:

{
  imports = [
    ../../modules/home/base.nix
    ../../modules/home/neovim.nix
    ../../modules/home/c-dev.nix
    ../../modules/home/vscode.nix
    ../../modules/home/niri.nix
    ../../modules/home/waybar.nix
    ../../modules/home/waybar-style.nix
  ];

  # Ultrawide 21:9 screen (stated by DavideMark, not checked with niri msg outputs)
  my.wallpaper.resolution = "3440x1440";

  my.waybar = {
    bluetooth = true;  # system side in modules/common/bluetooth.nix
    # a microphone is there (Trust GXT 232 USB); the module follows the default source
    microphone = true;
    # CPU sensor k10temp (Ryzen, Tctl is temp1), chosen by device path (hwmonN numbers change at boot);
    # read on the master, 2026-12-17: the same PCI address as the soyo and the s720
    temperatureHwmon = "/sys/devices/pci0000:00/0000:00:18.3/hwmon";
  };

  # Fixed interfaces (read on the machine, 2026-12-12), like soyo: the generic network module follows the default
  # route, which is the static one on the unplugged cable, and said "Wi-Fi off" while the Wi-Fi was working.
  my.waybar.ethernetInterface = "eno1";
  my.waybar.wifiInterface = "wlp10s0";
}
