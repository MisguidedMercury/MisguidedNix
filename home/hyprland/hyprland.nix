# Hyprland itself. Since Hyprland 0.55 the config is Lua (hyprland.lua); the
# files below are written to ~/.config/hypr/*.lua and loaded in name order.
# Colours come from ~/.config/hypr/theme.lua, which matugen rewrites every
# time the wallpaper changes (see theming.nix).
{ pkgs, ... }:

let
  plugins = pkgs.hyprlandPlugins;
in
{
  wayland.windowManager.hyprland = {
    enable = true;
    # Use the Hyprland and portal from the NixOS module (hosts/common/hyprland.nix).
    package = null;
    portalPackage = null;
    configType = "lua";
    # UWSM manages the session and graphical-session.target.
    systemd.enable = false;

    # Loaded at startup. Every plugin nixpkgs builds for this Hyprland is in
    # `pkgs.hyprlandPlugins`; add one here to load it:
    #   borders-plus-plus  csgo-vulkan-fix  hy3  hypr-darkwindow
    #   hypr-dynamic-cursors  hyprbars  hyprfocus  hyprgrass  hyprspace
    #   hyprsplit  hyprtasking  imgborders
    plugins = [
      plugins.hyprspace # SUPER+TAB workspace overview
      plugins.hypr-dynamic-cursors # cursor tilts as it moves; shake to find it
    ];

    extraLuaFiles = {
      "00-theme" = ./lua/theme.lua;
      "10-general" = ./lua/general.lua;
      "20-plugins" = ./lua/plugins.lua;
      "30-binds" = ./lua/binds.lua;
      "40-rules" = ./lua/rules.lua;
    };
  };
}
