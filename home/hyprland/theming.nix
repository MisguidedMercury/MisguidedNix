# Theming: one wallpaper drives every colour.
#
# Wayle sets the wallpaper (awww) and runs matugen on it. matugen reads
# ~/.config/matugen/config.toml (below) and renders the templates in
# ./templates into writable files that Hyprland, Kitty, GTK, fuzzel and
# hyprlock include, then reloads them. Change wallpaper with SUPER+W (picker),
# SUPER+SHIFT+W (next), `wayle wallpaper set <file>`, or Wayle's settings.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfgHome = config.xdg.configHome;
  tomlFormat = pkgs.formats.toml { };

  matugenConfig = {
    config = {
      # Wayle runs matugen non-interactively: never ask which colour to use.
      prefer = "saturation";
      fallback_color = "#7aa2f7";
      caching = false;
    };
    templates = {
      hyprland = {
        input_path = "${./templates/hyprland-theme.lua}";
        output_path = "${cfgHome}/hypr/theme.lua";
        post_hook = "hyprctl reload >/dev/null 2>&1 || true";
      };
      kitty = {
        input_path = "${./templates/kitty-colors.conf}";
        output_path = "${cfgHome}/kitty/colors-matugen.conf";
        post_hook = "pkill -USR1 -x kitty >/dev/null 2>&1 || true";
      };
      gtk3 = {
        input_path = "${./templates/gtk-colors.css}";
        output_path = "${cfgHome}/gtk-3.0/colors.css";
      };
      gtk4 = {
        input_path = "${./templates/gtk-colors.css}";
        output_path = "${cfgHome}/gtk-4.0/colors.css";
      };
      fuzzel = {
        input_path = "${./templates/fuzzel-colors.ini}";
        output_path = "${cfgHome}/fuzzel/colors.ini";
      };
      hyprlock = {
        input_path = "${./templates/hyprlock-colors.conf}";
        output_path = "${cfgHome}/hypr/hyprlock-colors.conf";
      };
    };
  };
in
{
  home.packages = [ pkgs.matugen ];

  xdg.configFile."matugen/config.toml".source =
    tomlFormat.generate "matugen-config.toml" matugenConfig;

  # First login: generate every colour file from a seed colour so nothing is
  # missing before the first wallpaper is set. Later rebuilds leave the
  # wallpaper's colours alone.
  home.activation.matugenInitialTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "${cfgHome}/hypr/theme.lua" ]; then
      run ${pkgs.matugen}/bin/matugen color hex "#7aa2f7" --mode dark \
        --config "${cfgHome}/matugen/config.toml" --continue-on-error --quiet || true
    fi
  '';

  # GTK: adw-gtk3 (libadwaita look for GTK3) with matugen's colours on top.
  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
    font = {
      name = "Noto Sans";
      size = 11;
    };
    gtk3.extraCss = "@import 'colors.css';";
    gtk4.extraCss = "@import 'colors.css';";
  };

  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
  };

  # Qt apps follow the GTK theme.
  qt = {
    enable = true;
    platformTheme.name = "gtk3";
  };

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
    size = 24;
    gtk.enable = true;
    hyprcursor.enable = true;
  };

  programs.kitty = {
    enable = true;
    font = {
      name = "JetBrainsMono Nerd Font";
      size = 12;
    };
    settings = {
      background_opacity = "0.92";
      window_padding_width = 8;
      confirm_os_window_close = 0;
      enable_audio_bell = false;
      shell_integration = "enabled";
    };
    extraConfig = ''
      # Colours from the wallpaper (matugen, see home/hyprland/theming.nix)
      include colors-matugen.conf
    '';
  };

  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        include = "${cfgHome}/fuzzel/colors.ini";
        font = "Noto Sans:size=12";
        terminal = "kitty";
        icon-theme = "Papirus-Dark";
        width = 40;
        lines = 12;
        horizontal-pad = 16;
        vertical-pad = 12;
        inner-pad = 8;
      };
      border = {
        width = 2;
        radius = 12;
      };
    };
  };

  programs.hyprlock = {
    enable = true;
    settings = {
      source = [ "${cfgHome}/hypr/hyprlock-colors.conf" ];
      general = {
        hide_cursor = true;
        grace = 3;
      };
      background = [
        {
          path = "screenshot";
          blur_passes = 3;
          blur_size = 8;
        }
      ];
      label = [
        {
          text = "$TIME";
          font_size = 72;
          font_family = "Noto Sans";
          color = "$on_surface";
          position = "0, 160";
          halign = "center";
          valign = "center";
        }
      ];
      input-field = [
        {
          size = "320, 56";
          outline_thickness = 2;
          outer_color = "$primary";
          inner_color = "$surface";
          font_color = "$on_surface";
          check_color = "$primary";
          fail_color = "$error";
          placeholder_text = "Password";
          fade_on_empty = false;
          rounding = 16;
          position = "0, -40";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };
}
