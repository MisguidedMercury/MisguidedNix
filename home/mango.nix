# MisguidedMango, user side. The desktop's files live in this repo under
# mango/ and are linked, not copied, so they stay editable (the settings
# panel writes keybinds.conf, rules.conf and local.conf; Quickshell reloads
# the bar the moment a .qml file is saved):
#
#   ~/.config/mango        -> mango/config   keys, rules, autostart, env, your overrides
#   ~/.local/share/mango   -> mango/share    bar (Quickshell), scripts, rofi/dunst/kitty templates, themes
#   ~/.local/state/mango   generated: palette, theme.conf, kitty colors, the bar's settings
#                          (seeded once from mango/state, then owned by the desktop)
#
# Changes made from the desktop show up as `git diff` in the repo.
{
  config,
  lib,
  pkgs,
  flakePath,
  ...
}:

let
  link = path: config.lib.file.mkOutOfStoreSymlink "${flakePath}/mango/${path}";
  stateDir = "${config.xdg.stateHome}/mango";

  # Wallpaper -> the 24 colors scripts/wallpaper-theme takes (replaces the
  # palette tool the original setup used).
  mango-palette = pkgs.writers.writePython3Bin "mango-palette" { flakeIgnore = [ "E501" ]; } (
    builtins.replaceStrings [ "@matugen@" ] [ (lib.getExe pkgs.matugen) ] (
      builtins.readFile ../pkgs/mango-palette.py
    )
  );

  # Password prompts (mounting drives, pkexec from the bar).
  mango-polkit = pkgs.writeShellScriptBin "mango-polkit" ''
    exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
  '';

  # GTK: the wallpaper picker recolors a copy of Orchis' Nord build
  # (scripts/gtk-theme), and picks the Colloid icon variant nearest the
  # palette.
  orchis = pkgs.orchis-theme.override { tweaks = [ "nord" ]; };
  # Only the variants gtk-theme picks from (each override is a separate,
  # smaller build; the plain package, Colloid-Dark, comes from the cache).
  colloid = [
    pkgs.colloid-icon-theme
    (pkgs.colloid-icon-theme.override {
      colorVariants = [
        "orange"
        "purple"
        "pink"
      ];
    })
    (pkgs.colloid-icon-theme.override {
      schemeVariants = [
        "nord"
        "everforest"
      ];
    })
    (pkgs.colloid-icon-theme.override {
      colorVariants = [ "grey" ];
      schemeVariants = [ "dracula" ];
    })
  ];

  defaultWallpaper = "${pkgs.nixos-artwork.wallpapers.nineish-dark-gray}/share/backgrounds/nixos/nix-wallpaper-nineish-dark-gray.png";
in
{
  xdg.configFile."mango".source = link "config";
  xdg.dataFile."mango".source = link "share";
  # Shown until you pick a wallpaper (theme.conf's first wallpaper line).
  xdg.dataFile."backgrounds/misguidedmango-default.png".source = defaultWallpaper;

  home.file.".themes/Orchis-Nord-Template".source = "${orchis}/share/themes/Orchis-Dark-Nord";
  xdg.configFile."swappy/config".source = link "share/swappy/config";
  # dunst is started with this file from autostart.conf; the link covers a
  # notification that arrives (D-Bus activation) before that.
  xdg.configFile."dunst/dunstrc".source = config.lib.file.mkOutOfStoreSymlink "${stateDir}/dunstrc";

  home.packages =
    with pkgs;
    [
      mango-palette
      mango-polkit
      matugen

      # the bar and what it runs
      quickshell
      rofi
      dunst
      libnotify
      btop
      awww # wallpaper daemon
      swayidle
      wlopm
      wlr-randr
      wlsunset # night light
      grim
      slurp
      swappy
      wl-clipboard
      cliphist
      pamixer
      pulsemixer
      pavucontrol
      pulseaudio # pactl
      playerctl
      brightnessctl
      networkmanagerapplet # nm-connection-editor
      qrencode # share Wi-Fi as a QR code
      imagemagick # wallpaper thumbnails
      xsettingsd
      nwg-look
      xdg-utils
      xdg-user-dirs
      glib # gsettings
      jq
      curl
      fd
      gawk
      procps
      psmisc
      util-linux # setsid, flock
      acpi
      python3

      # GTK and icon themes the picker switches between
      orchis
    ]
    ++ colloid;

  home.activation.misguidedMango = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    state="${stateDir}"
    run mkdir -p "$state" "$HOME/Screenshots" "$HOME/.cache/mango"

    # Generated files, seeded once: after that the wallpaper picker owns them.
    for f in ${../mango/state}/*; do
      [ -e "$state/$(basename "$f")" ] || run install -m644 "$f" "$state/"
    done
    [ -e "$state/dunstrc" ] || run install -m644 ${../mango/share/dunst/dunstrc} "$state/dunstrc"

    # Quickshell fills a .qmlls.ini (its QML import paths) where one exists,
    # so the QML language server in Zed knows its types.
    if [ -d "${flakePath}/mango/share" ]; then
      for d in quickshell quickshell-network quickshell-lock; do
        [ -e "${flakePath}/mango/share/$d/.qmlls.ini" ] || run touch "${flakePath}/mango/share/$d/.qmlls.ini"
      done
    fi

    # GTK colored from the default palette, the first time only.
    if [ ! -d "$HOME/.themes/Orchis-Wallpaper" ] && [ ! -d "$HOME/.themes/Orchis-Wallpaper-B" ]; then
      ini() { ${pkgs.gnused}/bin/sed -n "s/^$1 *= *//p" "$state/colors.ini"; }
      ansi() { ${pkgs.gawk}/bin/awk -v k="color$1" '$1 == k {print $2}' "$state/kitty-theme.conf"; }
      PATH="${
        lib.makeBinPath (
          with pkgs;
          [
            coreutils
            gnused
            gawk
            findutils
            gnugrep
            glib
            dbus
            libnotify
            procps
          ]
        )
      }:$PATH" run ${pkgs.bash}/bin/sh ${../mango/share/scripts/gtk-theme} \
        "$(ini background)" "$(ini background-alt)" "$(ini border)" "$(ini primary)" \
        "$(ini alert)" "$(ansi 2)" "$(ansi 3)" "$(ansi 5)" || true
    fi
  '';
}
