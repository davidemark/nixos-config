{ config, pkgs, ... }:

{
  imports = [
    # Generate on the machine itself: sudo nixos-generate-config --show-hardware-config > hosts/d3d3/hardware-configuration.nix
    ./hardware-configuration.nix
    ../../modules/common/workstation.nix
    ../../modules/common/remote-shutdown-key.nix
    ../../modules/common/base.nix
    ../../modules/common/dev.nix
    ../../modules/common/telegram.nix
    ../../modules/common/audio.nix
    ../../modules/common/fonts.nix
    ../../modules/common/portal.nix
    ../../modules/common/optical.nix
  ];

  # Dell OptiPlex 790 USFF (i5 2nd gen, 2011): to check on the machine. Its BIOS boots both
  # UEFI and Legacy; if it is installed in Legacy mode, use GRUB on the disk like s720.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "d3d3";

  # DHCP through NetworkManager until the home address is chosen (DavideMark picks it in the .100-.199 block).
  # TODO once the host is installed: add the fixed address and Wake-on-LAN, as the other desktops do, with the real
  # interface name from `ip link show` (an OptiPlex 790 usually has eno1, to check) and the chosen address. The BIOS
  # wake setting must be on too:
  #
  #   my.staticNetwork = { interface = "<interface>"; address = "192.168.1.<n>"; };
  #   my.wakeOnLan.interface = "<interface>";

  services.thermald.enable = true;

  environment.systemPackages = with pkgs; [
    dwarf-fortress
  ];
}
