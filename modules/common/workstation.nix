# What every NixOS workstation has in common besides the shared modules: the user, the lock screen
# PAM service, the stateVersion and the passwordless poweroff and reboot (remote-poweroff.nix). The SSH keys are the shared list
# in ssh-keys.nix; the hosts add their own groups on top. The fixed LAN address (static-network.nix) and Wake-on-LAN
# (wake-on-lan.nix) are options that each host sets.
{ ... }:

{
  imports = [ ./remote-poweroff.nix ./ssh-keys.nix ./static-network.nix ./wake-on-lan.nix ];

  users.users.davidemark = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" "input" ];
  };

  security.pam.services.swaylock = {};

  system.stateVersion = "26.05";
}
