# Midra (formerly Radahn): Intel CPU + iGPU, NVIDIA RTX 3050 Ti Laptop GPU.
{ ... }:

{
  imports = [
    ../common
    ./hardware-configuration.nix
    ./nvidia.nix
    ./disko.nix
  ];
}
