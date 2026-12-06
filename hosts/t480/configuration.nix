{ config, pkgs, ... }:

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
    ../../modules/common/indigo-diag.nix
    ../../modules/common/bluetooth.nix
    ../../modules/common/steam.nix
    ../../modules/common/gaming.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "t480";

  # Static IP — ThinkPad T480 ethernet is typically enp0s31f6, verify with: ip link show
  networking.networkmanager.unmanaged = [ "interface-name:enp0s31f6" ];
  networking.interfaces.enp0s31f6 = {
    useDHCP = false;
    ipv4.addresses = [{ address = "192.168.1.102"; prefixLength = 24; }];
  };
  networking.defaultGateway = "192.168.1.1";
  # With the cable unplugged, the static routes above stay in the table with metric 0 and win
  # over Wi-Fi (metric 600), killing IPv4. Tell the kernel to skip routes on a link that is down.
  boot.kernel.sysctl = {
    "net.ipv4.conf.all.ignore_routes_with_linkdown" = 1;
    "net.ipv4.conf.default.ignore_routes_with_linkdown" = 1;
    "net.ipv4.conf.enp0s31f6.ignore_routes_with_linkdown" = 1;
  };
  networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];

  users.users.davidemark = {
    # add "libvirtd" to extraGroups (in workstation.nix) with the VMs below
    # claude-rc (its Claude sessions) can log in as this user, without port, agent or X11 forwarding. No root and
    # no passwordless sudo: it works on the repos and reads state. No `from=` on purpose: a Tailscale 100.x address
    # does not go in this public repo.
    openssh.authorizedKeys.keys = [
      "no-port-forwarding,no-agent-forwarding,no-X11-forwarding ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILXgpPCH+zxH7F0uu5YS2CVxdZAydY4+gUffvFIWFhOY davidemark@claude-rc"
    ];
  };

  services.tailscale.enable = true;

  # Speakers and microphone start muted at every login; the XF86AudioMute and XF86AudioMicMute keys unmute them.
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

  # VMs (virt-manager + libvirt), disabled 2026-10-23: only a win98 VM, unused since July.
  # Uncomment these three lines and add "libvirtd" to extraGroups to bring them back.
  # virtualisation.libvirtd.enable = true;
  # virtualisation.spiceUSBRedirection.enable = true;
  # programs.virt-manager.enable = true;

  # Electron apps (vscode, obsidian) use the Wayland backend instead of X11 through xwayland-satellite.
  # Needs a new login to take effect.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  environment.systemPackages = with pkgs; [
    brightnessctl
    bruno
    distrobox
    dwarf-fortress
    obsidian
    ollama  # on demand for pinolo: run `ollama serve`, models stay in ~/.ollama
  ];
}