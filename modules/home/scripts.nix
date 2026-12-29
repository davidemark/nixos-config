# The scripts are plain files in scripts/home/ (shellcheck works on them); this module installs them
# in ~/.local/bin.
{ config, pkgs, ... }:
{
  # Opens the Claude sessions running on claude-rc. Naming convention for every Claude session:
  # <host>-<session-name>, so on claude-rc: claude-rc-orchestrator, claude-rc-indigo, claude-rc-maintenance.
  home.file.".local/bin/crc" = {
    executable = true;
    source = ../../scripts/home/crc.sh;
  };

  # Sends a PDF or an image (PNG, JPEG) to DavideMark through the Indigo Telegram bot. Copy of indigo/client/indigo-send
  # (private repo): keep the two in sync. See the second-brain note 08-Homelab/01-Indigo.
  home.file.".local/bin/indigo-send" = {
    executable = true;
    source = ../../scripts/home/indigo-send.sh;
  };

  # Mod+I: CPU, memory, disk (and battery/temperature where the PC has them) as a mako popup for a
  # few seconds. They are not in the waybar any more. The fixed id makes a second press replace it.
  home.file.".local/bin/system-information-popup" = {
    executable = true;
    source = pkgs.replaceVars ../../scripts/home/system-information-popup.sh {
      notify_send = "${pkgs.libnotify}/bin/notify-send";
    };
  };

  # Mod+Shift+B (hosts with modules/common/bluetooth.nix): Bluetooth on/off with a mako popup.
  home.file.".local/bin/bluetooth-toggle" = {
    executable = true;
    source = pkgs.replaceVars ../../scripts/home/bluetooth-toggle.sh {
      notify_send = "${pkgs.libnotify}/bin/notify-send";
    };
  };

  # brightness up|down|get|set N: the brightness keys of niri. It picks the real panel backlight (raw before platform
  # before firmware) and logs a failure to the journal.
  home.file.".local/bin/brightness" = {
    executable = true;
    source = pkgs.replaceVars ../../scripts/home/brightness.sh {
      brightnessctl = "${pkgs.brightnessctl}/bin/brightnessctl";
    };
  };

  # term-grid 2x2 (Mod+Shift+Return) and term-grid 1+2 (Mod+Ctrl+Return): foot terminals in two 50% columns on the
  # current niri workspace, four (two per column) or three (one and two). It waits for each window to open instead of sleeping a fixed time.
  home.file.".local/bin/term-grid" = {
    executable = true;
    source = pkgs.replaceVars ../../scripts/home/term-grid.sh {
      jq = "${pkgs.jq}/bin/jq";
    };
  };

  # send-to <host> <file-or-folder> [dest]: rsync to another PC, LAN first, then Tailscale.
  home.file.".local/bin/send-to" = {
    executable = true;
    source = ../../scripts/home/send-to.sh;
  };

  # build-for <host> builds the system of another PC here; apply-from <builder>, run on that PC, copies it and
  # prepares the next boot. For a PC that cannot build for itself (the hp, 2 GB of RAM).
  home.file.".local/bin/build-for" = {
    executable = true;
    source = ../../scripts/home/build-for.sh;
  };
  home.file.".local/bin/apply-from" = {
    executable = true;
    source = ../../scripts/home/apply-from.sh;
  };

  # nix-clean: delete old system generations, keeping the one in use and the previous one (rollback),
  # then collect the garbage and refresh the bootloader entries. Alias in bash.nix, same on every host.
  home.file.".local/bin/nix-clean" = {
    executable = true;
    source = ../../scripts/home/nix-clean.sh;
  };

  # wol <name>: Wake-on-LAN, from this PC at home and through claude-rc elsewhere. The names and MAC
  # addresses are in ~/.config/wol/hosts, written by hand on each machine: never in this repo.
  # Same script as python-scripts/wake-on-lan (private repo): keep the two identical.
  home.file.".local/bin/wol" = {
    executable = true;
    text = "#!${pkgs.python3}/bin/python3\n" + builtins.readFile ../../scripts/home/wol.py;
  };
}
