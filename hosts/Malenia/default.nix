# Malenia: AMD CPU + Intel Arc B570.
{ ... }:

{
  imports = [
    ../common
    ./hardware-configuration.nix
    ./intel-arc.nix
    ./disko.nix
  ];
}
