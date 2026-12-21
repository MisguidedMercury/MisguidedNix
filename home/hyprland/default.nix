# Hyprland desktop for mercury: compositor config (Lua, Hyprland 0.57+),
# plugins, Wayle shell, theming and the small services a desktop needs.
{ ... }:

{
  imports = [
    ./hyprland.nix
    ./wayle.nix
    ./theming.nix
    ./services.nix
    ./apps.nix
  ];
}
