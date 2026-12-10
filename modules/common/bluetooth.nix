# Bluetooth stack and tools (off at boot), for the hosts with a Bluetooth adapter.
{ config, pkgs, ... }:

{
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = false;  # off at boot, turn it on with Mod+Shift+B, blueman or bluetui
  services.blueman.enable = true;

  environment.systemPackages = with pkgs; [
    bluetui
  ];
}