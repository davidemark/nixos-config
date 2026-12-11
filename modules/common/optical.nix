# CD/DVD support for a PC with an optical drive (today only d3d3). Light on purpose: udisks2 lets the
# file manager (Thunar, through gvfs from portal.nix) mount a disc with a click, the two small command-line
# tools read, burn and rip. A graphical burner (xfburn, light GTK) or a ripper with tags (abcde) is a
# one-line addition, left out until DavideMark asks for it.
{ pkgs, ... }:

{
  services.udisks2.enable = true;

  environment.systemPackages = with pkgs; [
    xorriso      # burn and read data discs and ISO images: xorriso -as cdrecord ..., or `xorriso -dev /dev/sr0`
    cdparanoia   # rip audio CDs to WAV: cdparanoia -B
  ];
}
