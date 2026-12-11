# NVIDIA driver and the CachyOS kernel for master (RTX 4070).
{ config, pkgs, ... }:

{
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;

  # Binary cache of the nix-cachyos-kernel project, so the kernel is downloaded and not built here.
  # Address and public key come from its docs/binary-cache.md (both are public). Only master imports
  # this file. The cache must be active BEFORE the first build of the kernel: apply it once first.
  nix.settings.substituters = [ "https://cache.lantian.pub/lantian" ];
  nix.settings.trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];

  # Driver NVIDIA proprietario — necessario per RTX 4070, no nouveau
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;          # richiesto per Wayland/Niri
    powerManagement.enable = false;      # non serve, non è un laptop
    open = false;                        # kernel module proprietario, più stabile del driver open per la serie 40
    nvidiaSettings = true;
    # IMPORTANTE: con nix-cachyos-kernel va referenziato così,
    # non con pkgs.linuxPackages.nvidiaPackages — altrimenti
    # nix prova a buildare il modulo contro il kernel sbagliato
    # e i due driver collidono (vedi issue #13 del repo).
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    NVD_BACKEND = "direct";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };
}
