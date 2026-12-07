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
    ../../modules/common/indigo-diag.nix
    ../../modules/common/bluetooth.nix
    ../../modules/common/steam.nix
    ../../modules/common/gaming.nix
    ../../modules/common/nvidia.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "master";

  # Static IP — verify interface name with: ip link show (desktop NICs vary)
  # TODO: replace enp3s0 with actual interface name if different
  networking.networkmanager.unmanaged = [ "interface-name:enp3s0" ];
  networking.interfaces.enp3s0 = {
    useDHCP = false;
    ipv4.addresses = [{ address = "192.168.1.100"; prefixLength = 24; }];
  };
  networking.defaultGateway = "192.168.1.1";
  networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];

  services.tailscale.enable = true;

  environment.systemPackages = with pkgs; [
    distrobox
    dwarf-fortress
    obsidian
    prismlauncher
    qbittorrent
  ];

  # Ollama on the RTX 4070 through Vulkan: the Vulkan build is in the official binary cache (the CUDA build is not and
  # would be compiled from source). Slower than CUDA but fine for Spring AI development.
  services.ollama.package = pkgs.ollama-vulkan;
}
