{ lib, config, pkgs, ... }:
let
  cfg = config.my.indigoDiagnostics;
  # Key of the tools container, the relay for the bot's /diagnostics (bot -> tools -> PC). Its own key, used for nothing else.
  toolsDiagKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINpmw7cHPWbkDjB8DXUer8XwCGLG7gIDddW0PqqaTDUP davidemark@tools-diag";
  # Own key of the new relay user on tools (phase 1 of the rename, 2026-12-22). Public key, not a secret.
  toolsDiagnosticsKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHBKWlJSHtANvxs05vnXSXwr2FWrxjcLNULRNqrhmMUC davidemark@tools-diagnostics";
  script = pkgs.writeShellScript "indigo-diag" (builtins.readFile ./indigo-diagnostics.sh);
  # Same script under the full name, for the new user (rename in phases, see the vault note 08-Homelab/01-Indigo).
  scriptFull = pkgs.writeShellScript "indigo-diagnostics" (builtins.readFile ./indigo-diagnostics.sh);
in
{
  options.my.indigoDiagnostics.toolsFrom = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    # Same method on every host (decision of DavideMark, 2026-12-24): the LAN address of the tools container and the Tailscale range.
    default = "192.168.1.14,100.64.0.0/10"; # secrets-ok: the CGNAT range, not an address
    description = "Value of from= for the tools container key (comma separated sshd patterns, CIDR allowed). null: the key is not authorized on this host.";
  };

  options.my.indigoDiagnostics.botLanKey = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Authorize the bot's own key from the LAN. Off where the tools relay is proven live (soyo).";
  };

  config = lib.mkMerge [ {
    # smartctl is run by the daily service below as root; the script finds it on the system PATH
    environment.systemPackages = [ pkgs.smartmontools ];

    # Disk health without root at /diagnostics time (option C of DavideMark): once a day, as root, the diagnostics script
    # runs itself (it calls smartctl when it is root) and the disk_* lines it prints are saved in a world-readable file.
    # The unprivileged diagnostics script only reads that file (never smartctl). Contract of the lines: see
    # indigo-diagnostics.sh ("disk_checked_s") and the vault note 08-Homelab/01-Indigo.
    systemd.services.indigo-diagnostics-disk = {
      description = "Disk health summary for the Indigo diagnostics (smartctl as root, read without privileges)";
      serviceConfig = {
        Type = "oneshot";
        StateDirectory = "indigo-diagnostics";
        StateDirectoryMode = "0755";
        TimeoutSec = 180;
        Nice = 19;
        IOSchedulingClass = "idle";
      };
      path = [ pkgs.coreutils pkgs.gnugrep ];
      script = ''
        out=/var/lib/indigo-diagnostics
        tmp=$(mktemp "$out/disk.XXXXXX")
        ${script} | grep -E '^disk_(health_ok|wear_percent|spare_percent|spare_threshold|critical_warning|media_errors|temp_c|power_hours|written_gb)=[0-9.]+( disk_spare_threshold=[0-9.]+)?$' > "$tmp" || true
        if [ -s "$tmp" ]; then
          echo "checked_epoch=$(date +%s)" >> "$tmp"
          chmod 644 "$tmp"
          mv "$tmp" "$out/disk"
        else
          rm -f "$tmp"
        fi
      '';
    };
    systemd.timers.indigo-diagnostics-disk = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "5min";
        OnCalendar = "daily";
        Persistent = true;
        RandomizedDelaySec = "30min";
      };
    };

    # Read-only host diagnostics for the Indigo bot (/diagnostics). Forced command, no shell access.
    # indigo-diagnostics.sh is a copy of host/indigo-diag in the indigo repo: keep the two equal.
    users.groups.indigo-diag = { };
    users.users.indigo-diag = {
      isSystemUser = true;
      group = "indigo-diag";
      shell = pkgs.bash;          # sshd runs the forced command through the user's shell: nologin would refuse it
      hashedPassword = "*";       # no password login, but not "locked" for sshd
      openssh.authorizedKeys.keys =
        # the bot straight from the LAN: stays on a host until the tools relay is proven live there (my.indigoDiagnostics.botLanKey)
        lib.optional cfg.botLanKey
          ''from="192.168.1.13",command="${script}",restrict ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHfrXb33wwICbnqmr3Sww6abbuU7qwsYavNwE8mBnOhj davidemark@indigo-diag''
      ++ lib.optional (cfg.toolsFrom != null)
        ''from="${cfg.toolsFrom}",command="${script}",restrict ${toolsDiagKey}'';
    };
  }

    # Phase (a) of the rename to full names: the new user next to the old one, same restrictions (forced read-only
    # command, restrict, from=). Only the key of the new tools relay user (the bot goes through tools); the old user keeps its keys until
    # the bot and tools have moved to the new name and DavideMark agrees to remove it.
    (lib.mkIf (cfg.toolsFrom != null) {
      users.groups.indigo-diagnostics = { };
      users.users.indigo-diagnostics = {
        isSystemUser = true;
        group = "indigo-diagnostics";
        shell = pkgs.bash;          # sshd runs the forced command through the user's shell: nologin would refuse it
        hashedPassword = "*";       # no password login, but not "locked" for sshd
        openssh.authorizedKeys.keys = [
          ''from="${cfg.toolsFrom}",command="${scriptFull}",restrict ${toolsDiagnosticsKey}''
        ];
      };
    })
  ];
}
