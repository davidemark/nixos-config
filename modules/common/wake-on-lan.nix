# Wake-on-LAN on the wired card. Set my.wakeOnLan.interface in the host file (the BIOS option must be on too).
# The .link file made by networking.interfaces.<name>.wakeOnLan.enable is not enough on some cards (Realtek):
# at runtime they stay on "Wake-on: d". So a oneshot service sets "g" again at every boot.
# Check after a rebuild: `sudo ethtool <interface> | grep Wake-on` must say "Wake-on: g". The MAC never goes in this repo.
{ config, lib, pkgs, ... }:

let
  cfg = config.my.wakeOnLan;
  interface = cfg.interface;
in
{
  options.my.wakeOnLan = {
    interface = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "enp1s0";
      description = "Wired interface that must wake the PC. Null: Wake-on-LAN is not set up on this host.";
    };
    startAfterAddresses = lib.mkEnableOption "starting the service after network-addresses-<interface> (needed on the s720, where TLP resets the setting a moment later)";
  };

  config = lib.mkIf (interface != null) {
    networking.interfaces.${interface}.wakeOnLan.enable = true;

    systemd.services."wol-${interface}" = {
      description = "Enable Wake-on-LAN on ${interface}";
      after = [ "sys-subsystem-net-devices-${interface}.device" ]
        ++ lib.optional cfg.startAfterAddresses "network-addresses-${interface}.service";
      bindsTo = [ "sys-subsystem-net-devices-${interface}.device" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.ethtool}/bin/ethtool -s ${interface} wol g";
      };
    };
  };
}
