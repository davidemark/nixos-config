{ pkgs, ... }:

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

  # Fixed address on the wired card.
  my.staticNetwork = { interface = "enp1s0"; address = "192.168.1.101"; };

  # Wake-on-LAN on the wired card. TLP reset it a moment later (WOL_DISABLE=Y by default, see below), so the service
  # starts after the address is set.
  my.wakeOnLan = { interface = "enp1s0"; startAfterAddresses = true; };

  # claude-rc (its Claude sessions) can log in as root with its ed25519 key, to power the s720 off
  # and to work on it without a password.
  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILXgpPCH+zxH7F0uu5YS2CVxdZAydY4+gUffvFIWFhOY davidemark@claude-rc"
  ];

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