{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common/workstation.nix
    ../../modules/common/base.nix
    ../../modules/common/dev.nix
    ../../modules/common/telegram.nix
    ../../modules/common/tor-browser.nix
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

  networking.hostName = "t480";

  # Fixed address on the wired card (the ThinkPad T480 ethernet is enp0s31f6, see `ip link show`).
  my.staticNetwork = { interface = "enp0s31f6"; address = "192.168.1.102"; };

  # Speakers and microphone start muted at every login; the XF86AudioMute and XF86AudioMicMute keys (and Shift+XF86AudioMute for the mic) unmute them.
  my.audio.startMuted = true;

  # The LEDs of the speaker-mute and mic-mute keys stay off, whatever the mute state (DavideMark, 2026-11-29: they were
  # always on). Their kernel triggers (audio-mute, audio-micmute) would relight them on every toggle, so the
  # triggers are detached ("none") and the brightness set to 0. A udev rule starts the unit when the LEDs appear
  # (they may show up after boot), and the unit also runs after every resume. No visual feedback of the mute
  # state any more: the waybar audio module still shows it.
  services.udev.extraRules = ''
    SUBSYSTEM=="leds", KERNEL=="platform::mute|platform::micmute", TAG+="systemd", ENV{SYSTEMD_WANTS}+="mute-leds-off.service"
  '';
  systemd.services.mute-leds-off = {
    description = "Keep the mute key LEDs off";
    wantedBy = [ "multi-user.target" "suspend.target" "hibernate.target" "hybrid-sleep.target" "suspend-then-hibernate.target" ];
    after = [ "suspend.target" "hibernate.target" "hybrid-sleep.target" "suspend-then-hibernate.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      for led in /sys/class/leds/platform::mute /sys/class/leds/platform::micmute; do
        [ -d "$led" ] || continue
        echo none > "$led/trigger"
        echo 0 > "$led/brightness"
      done
    '';
  };

  # Closing the lid never suspends, on battery, on mains or docked (decision of DavideMark, 2026-11-29). niri turns
  # the internal panel off with the lid closed and the 3 minute swaylock still applies. The t480 stays on: watch the
  # heat if it goes in a bag. Only this host: the other hosts keep logind's default (suspend).
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  services.tlp.enable = true;
  # Charge thresholds for both batteries (internal BAT0, external BAT1): start charging at 75%, stop at 80%,
  # to slow wear. They live in the battery controller, so a replaced battery comes back at 0/100: TLP
  # reapplies these at every boot and on plug/unplug. Only this host (hp has other batteries).
  services.tlp.settings = {
    START_CHARGE_THRESH_BAT0 = 75;
    STOP_CHARGE_THRESH_BAT0 = 80;
    START_CHARGE_THRESH_BAT1 = 75;
    STOP_CHARGE_THRESH_BAT1 = 80;
  };
  services.thermald.enable = true;

  environment.systemPackages = with pkgs; [
    brightnessctl
    bruno
    distrobox
    dwarf-fortress
    obsidian
    ollama  # on demand for pinolo: run `ollama serve`, models stay in ~/.ollama
  ];
}