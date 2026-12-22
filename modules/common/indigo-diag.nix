{ lib, config, pkgs, ... }:
let
  cfg = config.my.indigoDiag;
  # Key of the tools container, the relay for the bot's /diagnostics (bot -> tools -> PC). Its own key, used for nothing else.
  toolsDiagKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINpmw7cHPWbkDjB8DXUer8XwCGLG7gIDddW0PqqaTDUP davidemark@tools-diag";
  script = pkgs.writeShellScript "indigo-diag" (builtins.readFile ./indigo-diag.sh);
in
{
  options.my.indigoDiag.toolsFrom = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "Value of from= for the tools container key (comma separated sshd patterns, CIDR allowed). null: the key is not authorized on this host.";
  };

  options.my.indigoDiag.botLanKey = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Authorize the bot's own key from the LAN. Off where the tools relay is proven live (soyo).";
  };

  config = {
    # Read-only host diagnostics for the Indigo bot (/diagnostics). Forced command, no shell access.
    # indigo-diag.sh is a copy of host/indigo-diag in the indigo repo: keep the two equal.
    users.groups.indigo-diag = { };
    users.users.indigo-diag = {
      isSystemUser = true;
      group = "indigo-diag";
      shell = pkgs.bash;          # sshd runs the forced command through the user's shell: nologin would refuse it
      hashedPassword = "*";       # no password login, but not "locked" for sshd
      openssh.authorizedKeys.keys =
        # the bot straight from the LAN: stays on a host until the tools relay is proven live there (my.indigoDiag.botLanKey)
        lib.optional cfg.botLanKey
          ''from="192.168.1.13",command="${script}",restrict ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHfrXb33wwICbnqmr3Sww6abbuU7qwsYavNwE8mBnOhj davidemark@indigo-diag''
      ++ lib.optional (cfg.toolsFrom != null)
        ''from="${cfg.toolsFrom}",command="${script}",restrict ${toolsDiagKey}'';
    };
  };
}
