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
    modesetting.enable = true;          # required for Wayland/Niri
    powerManagement.enable = false;      # not needed, it is not a laptop
    open = false;                        # proprietary kernel module, more stable than the open driver for the 40 series
    nvidiaSettings = true;
    # IMPORTANT: with nix-cachyos-kernel it must be referenced like this,
    # not with pkgs.linuxPackages.nvidiaPackages, otherwise
    # nix tries to build the module against the wrong kernel
    # and the two drivers collide (see issue #13 of the repo).
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    NVD_BACKEND = "direct";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };
}
