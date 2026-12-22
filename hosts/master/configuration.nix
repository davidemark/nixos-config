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
    ../../modules/common/nvidia.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "master";

  # Static IP on the wired card (interface name read on the machine, 2026-12-12: eno1).
  networking.networkmanager.unmanaged = [ "interface-name:eno1" ];
  networking.interfaces.eno1 = {
    useDHCP = false;
    ipv4.addresses = [{ address = "192.168.1.100"; prefixLength = 24; }];
  };
  networking.defaultGateway = "192.168.1.1";
  networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];

  # With the cable unplugged the static default route (metric 0) stayed next to the Wi-Fi one ("linkdown") and could
  # win over it, killing IPv4. Same fix as on the t480: tell the kernel to skip routes on a link that is down.
  boot.kernel.sysctl = {
    "net.ipv4.conf.all.ignore_routes_with_linkdown" = 1;
    "net.ipv4.conf.default.ignore_routes_with_linkdown" = 1;
    "net.ipv4.conf.eno1.ignore_routes_with_linkdown" = 1;
  };

  # Wake-on-LAN on the wired card (for the bot's /wake and the `wol` command), as on soyo: the .link file alone may
  # leave the card on "Wake-on: d", so a oneshot service sets it again at boot. The BIOS option must be on too.
  # Check after the rebuild: `sudo ethtool eno1 | grep Wake-on` must say "Wake-on: g". The MAC never goes in this repo.
  networking.interfaces.eno1.wakeOnLan.enable = true;
  systemd.services.wol-eno1 = {
    description = "Enable Wake-on-LAN on eno1";
    after = [ "sys-subsystem-net-devices-eno1.device" ];
    bindsTo = [ "sys-subsystem-net-devices-eno1.device" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.ethtool}/bin/ethtool -s eno1 wol g";
    };
  };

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

  # The ollama unit has DevicePolicy=closed with an allow-list written for older NVIDIA drivers ("nvidia-frontend").
  # Driver 620 registers its character device as "nvidia" (major 195, see /proc/devices), so /dev/nvidia0 is blocked in
  # the service and Vulkan sees only the integrated GPU: ollama ran 100% on the CPU. Outside the sandbox the same binary
  # finds the RTX 4070. Add the two missing device groups (the list is merged with the module's one).
  systemd.services.ollama.serviceConfig.DeviceAllow = [ "char-nvidia" "char-nvidia-modeset" ];

  # The Indigo bot's /diagnostics reaches this PC through the tools container: from the LAN or, when the PC is on a
  # hotspot, through Tailscale (the whole range, never a single address).
  my.indigoDiagnostics.toolsFrom = "192.168.1.14,100.64.0.0/10"; # secrets-ok: the CGNAT range, not an address
}
