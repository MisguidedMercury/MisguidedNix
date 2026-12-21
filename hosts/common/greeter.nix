# Login screen: ReGreet (GTK 4) on greetd, inside the cage kiosk compositor.
# Styled to match the Hyprland desktop: dark, rounded, soft shadows and
# animated focus, over a wallpaper.
#
# Wallpaper: put an image at Wallpapers/greeter.jpg (or .png / .jpeg / .webp)
# in this repo, commit it, and run `update`. Until then the NixOS dark-grey
# wallpaper is used. The greeter can't read your home folder, so it can't
# follow the desktop wallpaper on its own; that's why it's a file in the repo.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  wallpaperDir = ../../Wallpapers;
  candidates = map (ext: wallpaperDir + "/greeter.${ext}") [
    "jpg"
    "jpeg"
    "png"
    "webp"
  ];
  custom = lib.findFirst builtins.pathExists null candidates;
  wallpaper =
    if custom != null then
      custom
    else
      "${pkgs.nixos-artwork.wallpapers.nineish-dark-gray}/share/backgrounds/nixos/nix-wallpaper-nineish-dark-gray.png";

  # Accent matches the desktop's default theme (matugen from #7aa2f7).
  accent = "#aec6ff";
  onAccent = "#122f60";
in
{
  services.displayManager.regreet = {
    enable = true;

    theme.name = "Adwaita"; # built into GTK 4; dark variant via settings below
    iconTheme = {
      package = pkgs.papirus-icon-theme;
      name = "Papirus-Dark";
    };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
    };
    font = {
      package = pkgs.noto-fonts;
      name = "Noto Sans";
      size = 13;
    };

    settings = {
      background = {
        path = "${wallpaper}";
        fit = "Cover";
      };
      GTK.application_prefer_dark_theme = true;
      appearance.greeting_msg = "Welcome back";
      widget.clock = {
        format = "%A, %B %d   %I:%M %p";
        resolution = "1s";
        label_width = 320;
      };
      commands = {
        reboot = [
          "systemctl"
          "reboot"
        ];
        poweroff = [
          "systemctl"
          "poweroff"
        ];
      };
    };

    extraCss = ''
      /* Login card and clock: floating, rounded, translucent dark glass. */
      frame.background {
        background-color: alpha(#121318, 0.82);
        border: 1px solid alpha(${accent}, 0.35);
        border-radius: 18px;
        box-shadow: 0 12px 40px alpha(black, 0.55);
        padding: 10px;
      }
      /* The clock (third overlay child) is pinned to the top edge by ReGreet;
         float it below the edge with all corners rounded instead. */
      overlay > frame.background:nth-child(3) {
        margin-top: 24px;
        border-radius: 18px;
        border-top-width: 1px;
        padding: 6px 18px;
      }

      label { color: #e2e2e9; }

      entry, passwordentry, combobox button, button {
        border-radius: 12px;
        min-height: 40px;
        transition: all 200ms cubic-bezier(0.05, 0.9, 0.1, 1.05);
      }
      entry, passwordentry, combobox button {
        background-color: alpha(#e2e2e9, 0.07);
        border: 1px solid transparent;
      }
      entry:focus-within, passwordentry:focus-within {
        border-color: ${accent};
        box-shadow: 0 0 0 3px alpha(${accent}, 0.25);
      }

      button.suggested-action {
        background-color: ${accent};
        color: ${onAccent};
        font-weight: bold;
        padding: 0 22px;
      }
      button.suggested-action:hover { background-color: shade(${accent}, 1.08); }

      button.destructive-action {
        background-color: alpha(#e2e2e9, 0.07);
        color: #e2e2e9;
      }
      button.destructive-action:hover {
        background-color: alpha(#ffb4ab, 0.85);
        color: #690005;
      }

      infobar, infobar > revealer > box {
        border-radius: 12px;
      }
    '';
  };

  # List only real sessions (Hyprland via UWSM first), and keep GTK able to
  # find its icons and themes.
  services.greetd.settings.default_session.command =
    let
      dataDirs = "${config.services.displayManager.sessionData.desktops}/share:/run/current-system/sw/share";
      cfg = config.services.displayManager.regreet;
    in
    "${pkgs.coreutils}/bin/env XDG_DATA_DIRS=${dataDirs} ${pkgs.dbus}/bin/dbus-run-session ${lib.getExe pkgs.cage} ${lib.escapeShellArgs cfg.cageArgs} -- ${lib.getExe cfg.package}";
}
