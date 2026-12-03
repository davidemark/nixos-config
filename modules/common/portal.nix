# XDG desktop portal, gvfs and thumbnails for the file manager and file dialogs.
{ config, pkgs, ... }:

{
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "*";
  };

  services.gvfs.enable = true;
  services.tumbler.enable = true;

  # The home-manager activation runs as a system service without XDG_RUNTIME_DIR. Its dconf step
  # loads the gvfs GIO module, which then starts a gvfsd-fuse on ~/.gvfs that crashes and leaves a
  # dead mount (Thunar: "Transport endpoint is not connected"). The local VFS keeps gvfs out of it.
  systemd.services."home-manager-davidemark".environment.GIO_USE_VFS = "local";
}
