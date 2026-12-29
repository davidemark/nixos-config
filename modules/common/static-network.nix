# Fixed LAN address on the wired card (the desktops and the t480). Set my.staticNetwork.interface and .address
# in the host file; the host keeps its Wi-Fi under NetworkManager. Gateway and DNS are the home ones, the same everywhere.
# The interface name is read on the machine (`ip link show`); the MAC never goes in this repo.
{ config, lib, ... }:

let
  cfg = config.my.staticNetwork;
  interface = cfg.interface;
in
{
  options.my.staticNetwork = {
    interface = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "enp1s0";
      description = "Wired interface with the fixed address. Null: the host uses DHCP through NetworkManager.";
    };
    address = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "192.168.1.100";
      description = "IPv4 address of the interface, with prefix length 24.";
    };
  };

  config = lib.mkIf (interface != null) {
    assertions = [{
      assertion = cfg.address != null;
      message = "my.staticNetwork.address must be set when my.staticNetwork.interface is set.";
    }];

    # NetworkManager leaves the wired card to the NixOS networking stack.
    networking.networkmanager.unmanaged = [ "interface-name:${interface}" ];
    networking.interfaces.${interface} = {
      useDHCP = false;
      ipv4.addresses = [{ address = cfg.address; prefixLength = 24; }];
    };
    networking.defaultGateway = "192.168.1.1";
    networking.nameservers = [ "192.168.1.11" "8.8.8.8" ];

    # With the cable unplugged, the static default route (metric 0) stays in the table next to the Wi-Fi one
    # ("linkdown") and can win over it, killing IPv4. Tell the kernel to skip routes on a link that is down.
    boot.kernel.sysctl = {
      "net.ipv4.conf.all.ignore_routes_with_linkdown" = 1;
      "net.ipv4.conf.default.ignore_routes_with_linkdown" = 1;
      "net.ipv4.conf.${interface}.ignore_routes_with_linkdown" = 1;
    };
  };
}
