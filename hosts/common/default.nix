# Everything Midra and Malenia share. Each host adds its hardware, GPU and disk.
{ ... }:

{
  imports = [
    ./base.nix
    ./user.nix
    ./hyprland.nix
    ./greeter.nix
    ./desktop.nix
    ./fonts.nix
    ./keyring.nix
    ./development.nix
  ];
}
