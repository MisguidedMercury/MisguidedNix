# MisguidedMango, system side: the Mango compositor (pinned to 0.14.4, see
# pkgs/mango-0.14.nix), its login session, portals, and the system services
# the Quickshell bar reads from. The desktop itself (bar, scripts, keys,
# theming) is per-user: home/mango.nix and ../../mango/.
{ pkgs, ... }:

let
  mango = pkgs.callPackage ../../pkgs/mango-0.14.nix { };

  # The login wrapper: reads ~/.config/mango/env (KITTY_CONFIG_DIRECTORY,
  # MANGO_STATE_DIR...) so everything Mango starts inherits it, then starts
  # Mango.
  mango-session = pkgs.writeShellScriptBin "mango-session" ''
    env_file="''${XDG_CONFIG_HOME:-$HOME/.config}/mango/env"
    if [ -f "$env_file" ]; then
      set -a
      # shellcheck disable=SC1090
      . "$env_file"
      set +a
    fi
    export XDG_CURRENT_DESKTOP=mango XDG_SESSION_DESKTOP=mango XDG_SESSION_TYPE=wayland
    exec ${mango}/bin/mango "$@"
  '';

  sessionPackage =
    (pkgs.writeTextDir "share/wayland-sessions/mango.desktop" ''
      [Desktop Entry]
      Name=Mango
      Comment=MisguidedMango: Mango with the Quickshell bar
      Exec=${mango-session}/bin/mango-session
      Type=Application
      DesktopNames=mango;wlroots
    '').overrideAttrs
      { passthru.providedSessions = [ "mango" ]; };
in
{
  environment.systemPackages = [
    mango # mango, mmsg
    mango-session
    pkgs.sound-theme-freedesktop # the pomodoro chime
  ];
  environment.pathsToLink = [ "/share/sounds" ];

  services.displayManager.sessionPackages = [ sessionPackage ];

  # What nixpkgs' programs.mango sets up, for this build.
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.mango = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
      "org.freedesktop.impl.portal.ScreenShot" = [ "wlr" ];
      "org.freedesktop.impl.portal.Inhibit" = [ "gtk" ];
    };
  };

  hardware.graphics.enable = true;
  security.polkit.enable = true;
  programs.dconf.enable = true;

  # File manager (Super + f) with archives, removable drives and thumbnails.
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };
  programs.xfconf.enable = true;
  services.gvfs.enable = true;
  services.tumbler.enable = true;
  services.udisks2.enable = true;

  # What the bar's modules talk to.
  services.upower.enable = true; # batteries
  services.power-profiles-daemon.enable = true; # power profile tile
  services.acpid.enable = true;
  hardware.bluetooth.enable = true; # Bluetooth rows in the network app
  # NetworkManager's connectivity check: the bar shows "sign-in page" /
  # "no internet" from it.
  networking.networkmanager.settings.connectivity = {
    enabled = true;
    uri = "http://nmcheck.gnome.org/check_network_status.txt";
    interval = 300;
  };
}
