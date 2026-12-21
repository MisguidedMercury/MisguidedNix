# Hyprland itself. Since Hyprland 0.55 the config is Lua (hyprland.lua); the
# files below are written to ~/.config/hypr/*.lua and loaded in name order.
# Colours come from ~/.config/hypr/theme.lua, which matugen rewrites every
# time the wallpaper changes (see theming.nix).
{ pkgs, osConfig, ... }:

let
  plugins = pkgs.hyprlandPlugins;

  # Display scale per host. Below 1 makes everything smaller, above 1 bigger;
  # "auto" lets Hyprland pick from the screen's size and resolution.
  # Pick a scale that divides the resolution evenly (1920x1080: 0.75, 0.8,
  # 0.9375, 1, 1.25, 1.5; 2560x1440: 1, 1.25, 1.6) or Hyprland rounds it to
  # the nearest one.
  displayScale =
    {
      Midra = "0.8"; # 1080p laptop panel: 1.0 felt huge, 0.75 too small
    }
    .${osConfig.networking.hostName} or ''"auto"'';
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
      "05-monitors" = pkgs.writeText "monitors.lua" ''
        -- Generated from displayScale in home/hyprland/hyprland.nix.
        -- "highrr": highest refresh rate at native resolution (120/165 Hz).
        hl.monitor({ output = "", mode = "highrr", position = "auto", scale = ${displayScale} })
      '';
      "10-general" = ./lua/general.lua;
      "20-plugins" = ./lua/plugins.lua;
      "30-binds" = ./lua/binds.lua;
      "40-rules" = ./lua/rules.lua;
    };
  };
}
