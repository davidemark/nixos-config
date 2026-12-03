# Tor Browser on t480, master and soyo only (not hp, d3d3, s720). The package bundles its own tor,
# so no tor daemon or service is needed.
{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.tor-browser ];
}
