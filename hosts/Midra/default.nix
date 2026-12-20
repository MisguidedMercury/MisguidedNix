# Midra (formerly Radahn): Intel CPU + NVIDIA GPU.
{ ... }:

{
  imports = [
    ../common
    ./hardware-configuration.nix
    ./nvidia.nix
    ./disko.nix
  ];
}
