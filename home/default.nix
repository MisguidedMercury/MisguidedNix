{ username, ... }:

{
  imports = [
    ./shell.nix
    ./git.nix
    ./zed.nix
    ./development.nix
    ./denial.nix
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "26.11";

  xdg.enable = true;

  # Wallpapers live in this repo (./Wallpapers) and are linked into ~/Pictures.
  home.file."Pictures/Wallpapers".source = ../Wallpapers;

  programs.home-manager.enable = true;
}
