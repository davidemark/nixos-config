{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common/workstation.nix
    ../../modules/common/remote-shutdown-key.nix
    ../../modules/common/base.nix
    ../../modules/common/dev.nix
    ../../modules/common/audio.nix
    ../../modules/common/fonts.nix
    ../../modules/common/portal.nix
    ../../modules/common/indigo-diagnostics.nix
    ../../modules/common/telegram.nix
  ];

  swapDevices = [{ device = "/swapfile"; size = 4096; }];

  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
  };
  # use amdgpu instead of radeon for better performance on Kabini (GX-222GC)
  boot.kernelParams = [ "amdgpu.cik_support=1" "radeon.cik_support=0" ];

  networking.hostName = "s720";

  # Static IP — unmanage from NetworkManager, configure via NixOS networking stack
  networking.networkmanager.unmanaged = [ "interface-name:enp1s0" ];
  networking.interfaces.enp1s0 = {
    useDHCP = false;
    ipv4.addresses = [{ address = "192.168.1.101"; prefixLength = 24; }];
    wakeOnLan.enable = true;
  };
  networking.defaultGateway = "192.168.1.1";
  networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];

  # The systemd .link (wakeOnLan.enable) is not enough: at runtime the Realtek card stayed on "Wake-on: d".
  # It sets WoL again at every boot. TLP reset it a moment later (WOL_DISABLE=Y by default, see below).
  systemd.services.wol-enp1s0 = {
    description = "Enable Wake-on-LAN on enp1s0";
    after = [ "sys-subsystem-net-devices-enp1s0.device" "network-addresses-enp1s0.service" ];
    bindsTo = [ "sys-subsystem-net-devices-enp1s0.device" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.ethtool}/bin/ethtool -s enp1s0 wol g";
    };
  };

  # claude-rc (its Claude sessions) can log in as root with its ed25519 key, to power the s720 off
  # and to work on it without a password.
  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILXgpPCH+zxH7F0uu5YS2CVxdZAydY4+gUffvFIWFhOY davidemark@claude-rc"
  ];

  services.tailscale.enable = true;

  services.tlp.enable = true;
  # By default TLP switches off Wake-on-LAN of the network cards: here it is needed to wake the PC from the off state.
  services.tlp.settings.WOL_DISABLE = "N";
  services.thermald.enable = true;

  environment.systemPackages = with pkgs; [
    distrobox
    dwarf-fortress
    qbittorrent
  ];
}