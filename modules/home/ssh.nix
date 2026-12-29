{ config, ... }:

# SSH client config for the homelab and the PCs, imported by every host (modules/home/base.nix). Each host has two names:
#   <name>     LAN address, works at home
#   <name>-ts  through Tailscale (MagicDNS short names, so no Tailscale IP is written in this public
#              repo), works anywhere. zimablade and indigo are not in the tailnet, so they are
#              reached by jumping through the homelab VM.
# Using the subnet route (accept-routes) instead would clash with other networks that also
# use 192.168.1.0/24.
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        IdentityFile = "~/.ssh/id_ed25519";
        AddKeysToAgent = "yes";
        ServerAliveInterval = 30;
        # Do not learn extra host keys (RSA, ECDSA) after login: known_hosts keeps only the
        # ed25519 key accepted the first time.
        UpdateHostKeys = "no";
      };

      homelab = { HostName = "192.168.1.11"; User = "root"; };
      "homelab-ts" = { HostName = "homelab"; User = "root"; };

      "claude-rc" = { HostName = "192.168.1.12"; User = "root"; };
      "claude-rc-ts" = { HostName = "claude-rc"; User = "root"; };

      # Home utilities container (Wake-on-LAN relay, used by the wol script). HostKeyAlias: one known_hosts
      # entry for both names.
      tools = { HostName = "192.168.1.14"; User = "root"; HostKeyAlias = "tools"; };
      "tools-ts" = { HostName = "tools"; User = "root"; HostKeyAlias = "tools"; };

      # JobFinch container on the Zimablade (user jobfinch runs the app with rootless podman).
      jobfinch = { HostName = "192.168.1.15"; User = "jobfinch"; };
      "jobfinch-ts" = { HostName = "192.168.1.15"; User = "jobfinch"; ProxyJump = "homelab-ts"; };

      # asset-watch container on the Zimablade (same style as jobfinch: user asset-watch).
      asset-watch = { HostName = "192.168.1.16"; User = "asset-watch"; };
      "asset-watch-ts" = { HostName = "192.168.1.16"; User = "asset-watch"; ProxyJump = "homelab-ts"; };

      zimablade = { HostName = "192.168.1.10"; User = "root"; };
      "zimablade-ts" = { HostName = "192.168.1.10"; User = "root"; ProxyJump = "homelab-ts"; };

      indigo = { HostName = "192.168.1.13"; User = "root"; };
      "indigo-ts" = { HostName = "192.168.1.13"; User = "root"; ProxyJump = "homelab-ts"; };

      # PDF delivery to the Indigo bot (indigo-send script): restricted user, its key can only
      # run "indigo receive" on the LXC.
      "indigo-send" = { HostName = "192.168.1.13"; User = "indigo-send"; };
      "indigo-send-ts" = { HostName = "192.168.1.13"; User = "indigo-send"; ProxyJump = "homelab-ts"; };

      # The PCs, same names on every PC. d3d3 has no fixed address yet.
      master = { HostName = "192.168.1.100"; User = "davidemark"; };
      "master-ts" = { HostName = "master"; User = "davidemark"; };
      s720 = { HostName = "192.168.1.101"; User = "davidemark"; };
      "s720-ts" = { HostName = "s720"; User = "davidemark"; };
      t480 = { HostName = "192.168.1.102"; User = "davidemark"; };
      "t480-ts" = { HostName = "t480"; User = "davidemark"; };
      soyo = { HostName = "192.168.1.103"; User = "davidemark"; };
      "soyo-ts" = { HostName = "soyo"; User = "davidemark"; };
      hp = { HostName = "192.168.1.104"; User = "davidemark"; };
      "hp-ts" = { HostName = "hp"; User = "davidemark"; };
      "d3d3-ts" = { HostName = "d3d3"; User = "davidemark"; };
    };
  };
}
