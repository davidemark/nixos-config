{ config, pkgs, ... }:

{
  imports = [
    ../../modules/home/base.nix
    ../../modules/home/neovim.nix
    ../../modules/home/vscode.nix
    ../../modules/home/niri.nix
    ../../modules/home/waybar.nix
    ../../modules/home/waybar-style.nix
  ];

  # Ultrawide 21:9 screen (stated by DavideMark, not checked with niri msg outputs)
  my.wallpaper.resolution = "3440x1440";

  my.waybar.bluetooth = true;  # system side in modules/common/bluetooth.nix

  # Fixed PC: cmatrix after 3 min idle, lock after 10, monitors off after 11
  my.idle.screensaver = true;
}
