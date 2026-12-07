# What every NixOS workstation has in common besides the shared modules: the user, the lock screen
# PAM service, the stateVersion and the passwordless poweroff and reboot (remote-poweroff.nix). The SSH keys are the shared list in ssh-keys.nix; the hosts add their own groups on top.
{ ... }:

{
  imports = [ ./remote-poweroff.nix ./ssh-keys.nix ];

  users.users.davidemark = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" "input" ];
  };

  security.pam.services.swaylock = {};

  system.stateVersion = "26.05";
}
