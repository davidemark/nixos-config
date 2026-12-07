# Remote shutdown asked from the Indigo bot: bot -> tools container -> desktop PC. Imported ONLY by the desktops;
# the assertion stops a build that adds it to a laptop. The key belongs to the tools container and is used for
# nothing else: it can only run the poweroff allowed by remote-poweroff.nix, whatever the client asks for, with
# no shell, terminal or forwarding. No from=: tools may connect over Tailscale or the LAN.
{ config, ... }:

let
  desktops = [ "s720" "master" "soyo" "d3d3" ];
  toolsShutdownKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB+fUU/qzDo4hpm0Q8GMoi1DeoBU2QFCCwDdxt8trgyG davidemark@tools-shutdown";
in
{
  assertions = [
    {
      assertion = builtins.elem config.networking.hostName desktops;
      message = "remote-shutdown-key.nix is for desktop PCs only, never for laptops.";
    }
  ];

  users.users.davidemark.openssh.authorizedKeys.keys = [
    ''restrict,command="/run/wrappers/bin/sudo -n /run/current-system/sw/bin/systemctl poweroff" ${toolsShutdownKey}''
  ];
}
