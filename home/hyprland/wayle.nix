# Wayle: bar, notifications, OSD, dashboard, wallpaper and device controls.
# This file is ~/.config/wayle/config.toml. Changes made in Wayle's settings
# app (SUPER+COMMA) go to ~/.config/wayle/runtime.toml and win over these
# defaults; `wayle config reset <key>` goes back to them. Docs: https://wayle.app
{ config, ... }:

{
  services.wayle = {
    enable = true;
    # Installs matugen and enables awww for the settings below.
    autoInstallDependencies = true;

    settings = {
      general = {
        font-sans = "Noto Sans";
        font-mono = "JetBrainsMono Nerd Font";
      };

      bar = {
        location = "top";
        scale = 1;
        rounding = "sm";
        inset-edge = 0.4;
        inset-ends = 0.6;
        background-opacity = 90;
        layout = [
          {
            monitor = "*";
            left = [
              "dashboard"
              "hyprland-workspaces"
              "window-title"
            ];
            center = [
              "clock"
              "media"
            ];
            right = [
              "systray"
              "notifications"
              "idle-inhibit"
              "hyprsunset"
              "bluetooth"
              "network"
              "volume"
              "battery"
              "power"
            ];
          }
        ];
      };

      modules.clock = {
        format = "%a %b %d  %I:%M %p";
      };

      # Colours come from the wallpaper (matugen also themes Hyprland, Kitty,
      # GTK, fuzzel and hyprlock; see theming.nix).
      styling = {
        theme-provider = "matugen";
        matugen-scheme = "tonal-spot";
        rounding = "md";
      };

      wallpaper = {
        engine-enabled = true;
        transition-type = "center";
        transition-duration = 1.0;
        cycling-directory = "${config.home.homeDirectory}/Pictures/Wallpapers";
        cycling-mode = "shuffle";
        # Turn on to change wallpaper (and colours) every 30 minutes.
        cycling-enabled = false;
        cycling-interval-mins = 30;
      };
    };
  };
}
