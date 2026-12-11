{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common/workstation.nix
    ../../modules/common/base.nix
    ../../modules/common/dev.nix
    ../../modules/common/audio.nix
    ../../modules/common/fonts.nix
    ../../modules/common/portal.nix
    ../../modules/common/bluetooth.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # HP Pavilion x2 Detachable (Atom x5-Z8300, Cherry Trail): it freezes now and then, even idle, and the journal
  # just stops (no shutdown, no OOM). The deep C-states of these Atoms are a known cause. This is an attempt, not a
  # confirmed fix: it costs some power and heat. If the freezes go on, also try processor.max_cstate=1, or disable
  # the deep idle state by hand.
  boot.kernelParams = [ "intel_idle.max_cstate=1" ];

  networking.hostName = "hp";

  services.tailscale.enable = true;

  # Like the t480: speakers and microphone muted at every login (Bluetooth is off at boot already)
  my.audio.startMuted = true;

  services.tlp.enable = true;
  services.thermald.enable = true;

  environment.systemPackages = with pkgs; [
    brightnessctl
  ];
}
