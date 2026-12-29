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
    ../../modules/common/nvidia.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "master";

  # Fixed address on the wired card (interface name read on the machine, 2026-12-12: eno1).
  my.staticNetwork = { interface = "eno1"; address = "192.168.1.100"; };

  # Wake-on-LAN on the wired card, for the bot's /wake and the `wol` command (BIOS option on too).
  my.wakeOnLan.interface = "eno1";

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

  # The ollama unit has DevicePolicy=closed with an allow-list written for older NVIDIA drivers ("nvidia-frontend").
  # Driver 620 registers its character device as "nvidia" (major 195, see /proc/devices), so /dev/nvidia0 is blocked in
  # the service and Vulkan sees only the integrated GPU: ollama ran 100% on the CPU. Outside the sandbox the same binary
  # finds the RTX 4070. Add the two missing device groups (the list is merged with the module's one).
  systemd.services.ollama.serviceConfig.DeviceAllow = [ "char-nvidia" "char-nvidia-modeset" ];
}
