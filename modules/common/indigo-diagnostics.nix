{ lib, config, pkgs, ... }:
let
  cfg = config.my.indigoDiagnostics;
  # The diagnostics script of the Indigo bot, under its full name (the user indigo-diagnostics runs it).
  diagnosticsScript = pkgs.writeShellScript "indigo-diagnostics" (builtins.readFile ./indigo-diagnostics.sh);
  # The same script for the OLD user indigo-diag. LEGACY: the old user, its group, its two keys and this script are
  # removed in the last phase of the rename (phase c), once the bot and tools use the new user and DavideMark agrees.
  legacyScript = pkgs.writeShellScript "indigo-diag" (builtins.readFile ./indigo-diagnostics.sh);
  # Key of the tools container for the new user (the relay for the bot's /diagnostics: bot -> tools -> PC).
  # Public key, not a secret. Used for nothing else.
  toolsKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHBKWlJSHtANvxs05vnXSXwr2FWrxjcLNULRNqrhmMUC davidemark@tools-diagnostics";
  # LEGACY: key of the same relay for the old user indigo-diag.
  legacyToolsKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINpmw7cHPWbkDjB8DXUer8XwCGLG7gIDddW0PqqaTDUP davidemark@tools-diag";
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
        ${diagnosticsScript} | grep -E '^disk_(health_ok|wear_percent|spare_percent|spare_threshold|critical_warning|media_errors|temp_c|power_hours|written_gb)=[0-9.]+( disk_spare_threshold=[0-9.]+)?$' > "$tmp" || true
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
    # LEGACY user indigo-diag (removed in phase c of the rename). indigo-diagnostics.sh is a copy of host/indigo-diagnostics in the indigo repo: keep the two equal.
    users.groups.indigo-diag = { };
    users.users.indigo-diag = {
      isSystemUser = true;
      group = "indigo-diag";
      shell = pkgs.bash;          # sshd runs the forced command through the user's shell: nologin would refuse it
      hashedPassword = "*";       # no password login, but not "locked" for sshd
      openssh.authorizedKeys.keys =
        # the bot straight from the LAN: stays on a host until the tools relay is proven live there (my.indigoDiagnostics.botLanKey)
        lib.optional cfg.botLanKey
          ''from="192.168.1.13",command="${legacyScript}",restrict ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHfrXb33wwICbnqmr3Sww6abbuU7qwsYavNwE8mBnOhj davidemark@indigo-diag''
      ++ lib.optional (cfg.toolsFrom != null)
        ''from="${cfg.toolsFrom}",command="${legacyScript}",restrict ${legacyToolsKey}'';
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
          ''from="${cfg.toolsFrom}",command="${diagnosticsScript}",restrict ${toolsKey}''
        ];
      };
    })
  ];
}
