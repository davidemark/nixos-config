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
  # TODO once the host is installed: add the static block the other desktops use, with the real interface name
  # from `ip link show` (an OptiPlex 790 usually has eno1, to check) and the chosen address:
  #
  #   networking.networkmanager.unmanaged = [ "interface-name:<iface>" ];
  #   networking.interfaces.<iface>.useDHCP = false;
  #   networking.interfaces.<iface>.ipv4.addresses = [{ address = "192.168.1.<n>"; prefixLength = 24; }];
  #   networking.defaultGateway = "192.168.1.1";
  #   networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];
  #
  # Wake-on-LAN, as on soyo and s720 (the wake setting must also be on in the BIOS):
  #
  #   networking.interfaces.<iface>.wakeOnLan.enable = true;
  #   systemd.services."wol-<iface>" = {
  #     description = "Enable Wake-on-LAN on <iface>";
  #     after = [ "sys-subsystem-net-devices-<iface>.device" ];
  #     bindsTo = [ "sys-subsystem-net-devices-<iface>.device" ];
  #     wantedBy = [ "multi-user.target" ];
  #     serviceConfig = { Type = "oneshot"; ExecStart = "${pkgs.ethtool}/bin/ethtool -s <iface> wol g"; };
  #   };

  services.tailscale.enable = true;

  services.thermald.enable = true;

  environment.systemPackages = with pkgs; [
    dwarf-fortress
  ];
}
