# SOYO M5 mini PC (Ryzen 3 4300U, Radeon Vega, 16 GB): small desktop for coding, games and experiments.
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common/workstation.nix
    ../../modules/common/remote-shutdown-key.nix
    ../../modules/common/base.nix
    ../../modules/common/dev.nix
    ../../modules/common/telegram.nix
    ../../modules/common/tor-browser.nix
    ../../modules/common/ollama.nix
    ../../modules/common/audio.nix
    ../../modules/common/fonts.nix
    ../../modules/common/portal.nix
    ../../modules/common/indigo-diagnostics.nix
    ../../modules/common/bluetooth.nix
    ../../modules/common/steam.nix
    ../../modules/common/gaming.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Integrated Radeon Vega: amdgpu loaded in the initrd for early KMS (Mesa/RADV come with niri and Steam).
  boot.initrd.kernelModules = [ "amdgpu" ];

  networking.hostName = "soyo";

  # DHCP through NetworkManager for now. TODO once the host is at home: replace this comment with the static block
  # the other hosts use (192.168.1.103/24 on enp1s0, interface unmanaged by NetworkManager).
  #
  #   networking.networkmanager.unmanaged = [ "interface-name:enp1s0" ];
  #   networking.interfaces.enp1s0.useDHCP = false;
  #   networking.interfaces.enp1s0.ipv4.addresses = [{ address = "192.168.1.103"; prefixLength = 24; }];
  #   networking.defaultGateway = "192.168.1.1";
  networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];

  # Wi-Fi RTL8821CE: with power saving on, the host stopped answering the LAN (SSH "No route to host").
  networking.networkmanager.wifi.powersave = false;

  # Wake-on-LAN on the wired card. As on the s720, the .link file alone may leave a Realtek card on "Wake-on: d",
  # so a oneshot service sets it again at boot.
  networking.interfaces.enp1s0.wakeOnLan.enable = true;
  systemd.services.wol-enp1s0 = {
    description = "Enable Wake-on-LAN on enp1s0";
    after = [ "sys-subsystem-net-devices-enp1s0.device" ];
    bindsTo = [ "sys-subsystem-net-devices-enp1s0.device" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.ethtool}/bin/ethtool -s enp1s0 wol g";
    };
  };

  services.tailscale.enable = true;

  # Electron apps (vscode, obsidian) use the Wayland backend, as on the t480.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  environment.systemPackages = with pkgs; [
    distrobox
    dwarf-fortress
    obsidian
  ];

  # The Indigo bot's /diagnostics reaches this PC through the tools container: from the LAN or, when the PC is on a
  # hotspot, through Tailscale (the whole range, never a single address).
  my.indigoDiagnostics.toolsFrom = "192.168.1.14,100.64.0.0/10"; # secrets-ok: the CGNAT range, not an address
  # /diagnostics through the tools relay was proven live on the soyo (2026-12-22): the bot's own LAN key goes away here.
  my.indigoDiagnostics.botLanKey = false;
}
