# Everything Midra and Malenia share. Each host adds its hardware, GPU and disk.
{ ... }:

{
  imports = [
    ./base.nix
    ./user.nix
    ./mango.nix
    ./greeter.nix
    ./build-cache.nix
    ./desktop.nix
    ./fonts.nix
    ./keyring.nix
    ./development.nix
  ];
}
