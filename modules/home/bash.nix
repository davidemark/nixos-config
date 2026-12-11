# Bash: aliases, session variables and the shell setup shared by every host.
{ config, pkgs, ... }:
{
  programs.bash = {
    enable = true;
    
    sessionVariables = {
      GTK_THEME = "catppuccin-frappe-blue-standard";
    };

    shellAliases = {
      ns = "niri-session";
      ff = "fastfetch";
      cc = "clear";
      crc = "$HOME/.local/bin/crc";
      nix-clean = "$HOME/.local/bin/nix-clean";
      wol = "$HOME/.local/bin/wol";
      send-to = "$HOME/.local/bin/send-to";
      build-for = "$HOME/.local/bin/build-for";
      apply-from = "$HOME/.local/bin/apply-from";
      sync-roms = "$HOME/repositories/bash-scripts/sync-roms";
      la = "ls -lh --color=auto";
      lla = "ls -lah --color=auto";
      grep = "grep --color=auto";
      vim = "nvim";
      nmcli-scan = "nmcli device wifi rescan";
      nmcli-list = "nmcli device wifi list";
      nixc = "nvim ~/repositories/nixos-config";
      nixt480 = "nvim ~/repositories/nixos-config/hosts/t480";
      nixs720 = "nvim ~/repositories/nixos-config/hosts/s720";
      build-t480 = "sudo nixos-rebuild switch --flake ~/repositories/nixos-config#t480";
      build-s720 = "sudo nixos-rebuild switch --flake ~/repositories/nixos-config#s720";
      build-hp = "sudo nixos-rebuild switch --flake ~/repositories/nixos-config#hp";
      build-master = "sudo nixos-rebuild switch --flake ~/repositories/nixos-config#master";
      build-d3d3 = "sudo nixos-rebuild switch --flake ~/repositories/nixos-config#d3d3";
      build-soyo = "sudo nixos-rebuild switch --flake ~/repositories/nixos-config#soyo";
    };
  };
}
