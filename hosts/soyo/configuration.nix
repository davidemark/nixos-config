# SOYO M5 mini PC (Ryzen 3 4300U, Radeon Vega, 16 GB): small desktop for coding, games and experiments.
{ pkgs, ... }:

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

  # DHCP through NetworkManager for now. TODO once the host is at home: add the fixed address, as the other hosts do
  # (192.168.1.103 on enp1s0):
  #
  #   my.staticNetwork = { interface = "enp1s0"; address = "192.168.1.103"; };
  #
  # The static module also sets the gateway and the DNS servers; until then the DNS servers are set here.
  networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];

  # Wi-Fi RTL8821CE: with power saving on, the host stopped answering the LAN (SSH "No route to host").
  networking.networkmanager.wifi.powersave = false;

  # Wake-on-LAN on the wired card (BIOS option on too).
  my.wakeOnLan.interface = "enp1s0";

  environment.systemPackages = with pkgs; [
    distrobox
    dwarf-fortress
    obsidian
  ];

  # The Indigo bot's /diagnostics reaches this PC through the tools container: from the LAN or, when the PC is on a
  # hotspot, through Tailscale (the whole range, never a single address).
  # /diagnostics through the tools relay was proven live on the soyo (2026-12-22): the bot's own LAN key goes away here.
  my.indigoDiagnostics.botLanKey = false;
}
