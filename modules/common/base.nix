# Base system for every workstation: nix settings and gc, locale, NetworkManager, niri, SSH, graphics, podman and the common packages.
{ config, pkgs, ... }:

{
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    max-jobs = 2;
    stalled-download-timeout = 90;
  };

  nixpkgs.config.allowUnfree = true;

  time.timeZone = "Europe/Rome";
  i18n.defaultLocale = "en_US.UTF-8";

  networking.networkmanager.enable = true;

  zramSwap.enable = true;

  # Keep kernel errors (e.g. the Bluetooth "Reading supported features failed") off the tty login
  # screen; they still go to the journal.
  boot.consoleLogLevel = 3;

  programs.niri.enable = true;
  programs.dconf.enable = true;

  # Tailscale on every workstation (the login is done by hand once: `sudo tailscale up`).
  services.tailscale.enable = true;

  # Electron apps (VS Code, Obsidian, Telegram) use the Wayland backend instead of X11 through xwayland-satellite.
  # Needs a new login to take effect.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # SSH logins with keys only (the shared key list is in ssh-keys.nix). A new PC adds its public key there before
  # its first install, because without a key nobody can log in over the network, only on the console.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  # Registries tried for short image names (e.g. `podman pull alpine`)
  virtualisation.containers.registries.settings.unqualified-search-registries = [
    "docker.io"
    "ghcr.io"
    "quay.io"
  ];

  environment.systemPackages = with pkgs; [
    brave-origin
    btop
    catppuccin-gtk
    claude-code
    fastfetch
    foot
    fuzzel
    git
    imv
    lazygit
    libarchive  # bsdtar: reads and writes zip, tar, 7z (bsdtar -a -cf x.zip dir)
    mako
    mgba  # Game Boy Advance emulator; the ROMs live in ~/games/roms (sync-roms keeps them in step with Drive)
    nchat
    neovim
    papirus-icon-theme
    playerctl
    podman
    podman-compose
    rclone
    rsync  # used by send-to, on both ends
    swaybg
    swayidle
    swaylock
    tailscale
    tmux
    tree
    unzip
    waybar
    wireplumber
    wl-clipboard
    xwayland-satellite
  ];

  # Thunar with the archive menu ("Extract here", "Create archive") for zip and 7z: file-roller reads 7z through
  # libarchive, so no p7zip is needed. Once, for every host.
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [ thunar-archive-plugin file-roller ];
  };
}
