# Malenia: AMD CPU + Intel Arc GPU.
{ ... }:

{
  imports = [
    ../common
    ./hardware-configuration.nix
    ./intel-arc.nix
    ./disko.nix
  ];
}
