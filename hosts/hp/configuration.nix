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
    ../../modules/common/indigo-diagnostics.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # HP Pavilion x2 Detachable (Atom x5-Z8300, Cherry Trail): it freezes now and then, even idle and sometimes at boot
  # when systemd starts (before the login), and the journal just stops (no shutdown, no OOM). The deep C-states of
  # these Atoms are a known cause. This is an attempt, not a confirmed fix: it costs some power and heat. Kernel
  # parameters, not a script, because they apply from the first moment of the boot. If the freezes go on, disable the
  # deep idle states by hand.
  boot.kernelParams = [ "intel_idle.max_cstate=1" "processor.max_cstate=1" ];

  networking.hostName = "hp";

  services.tailscale.enable = true;

  # Like the t480: speakers and microphone muted at every login (Bluetooth is off at boot already)
  my.audio.startMuted = true;

  # Fewer writes to the eMMC (29 GB, the system stays on it: no microSD). Weekly trim helps the controller wear-level;
  # the journal is capped but NOT volatile, because the logs of the previous boot (journalctl -b -1) are what explains
  # the freezes. No swapfile, no /tmp on tmpfs, no higher commit= on purpose (a freeze would lose more data).
  services.fstrim.enable = true;
  services.journald.settings.Journal.SystemMaxUse = "100M";

  services.tlp.enable = true;
  services.thermald.enable = true;

  environment.systemPackages = with pkgs; [
    brightnessctl
  ];

  # The brightnessctl udev rule: the video group (davidemark is in it) may write the backlight, so the brightness
  # keys do not depend on the logind session being ready right after the boot.
  services.udev.packages = [ pkgs.brightnessctl ];
}
