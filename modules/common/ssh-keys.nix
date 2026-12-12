# SSH standard for every NixOS workstation (imported by workstation.nix). One list of public keys: every PC accepts the
# keys of the other PCs and of the Mac m2, plus claude-rc without port, agent or X11 forwarding. Only the davidemark
# user, only ed25519, public keys only. A new PC adds its public key here (see the install procedure in the vault).
# Not listed yet (no key): d3d3. Indigo stays out.
#
# Each PC key has a passphrase, kept in the GNOME keyring that the login password opens: tick "Automatically unlock
# this key whenever I'm logged in" in the first prompt. The keyring and the gcr ssh agent are set here on purpose
# instead of relying on the niri module defaults.
{ ... }:

{
  users.users.davidemark.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDLsQmYJl3w+J571izFfLOLTDTi3Bx1QfeXgQkG+eij9 davidemark@t480"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP+f15kVkfeZyw/xJUTu/74wXcLMqnJJiNqHqTVpBCl1 davidemark@s720"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKU2+exK0myDoZTFR/eH7vTWwoBoVzov/TjR9GRsvUeT davidemark@soyo"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHYA/+UvldLhkDuvT95HTM2lCgzjZUa2UDIn9nUPUoLW davidemark@hp"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFc6Yy3O9O8dPBEFTAylelrH6b5PB6Ab2rll38KFzxV0 davidemark@master"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMh539iWFxVhqFpH5jtlm+ber7+DHyWXFhhSxOt+TJFH davidemark@m2"
    "no-port-forwarding,no-agent-forwarding,no-X11-forwarding ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILXgpPCH+zxH7F0uu5YS2CVxdZAydY4+gUffvFIWFhOY davidemark@claude-rc"
  ];

  services.gnome.gnome-keyring.enable = true;
  services.gnome.gcr-ssh-agent.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
}
