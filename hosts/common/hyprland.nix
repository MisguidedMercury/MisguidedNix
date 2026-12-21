# Hyprland (system side): the compositor, its login, portals and the system
# services the Wayle shell reads from. The look, keybinds, Wayle, plugins and
# theming are per-user, in home/hyprland/.
{ config, pkgs, ... }:

{
  programs.hyprland = {
    enable = true;
    # UWSM starts Hyprland as a systemd session, so graphical-session.target
    # (and every user service hooked to it: Wayle, hypridle, polkit agent,
    # clipboard history) starts and stops with the desktop.
    withUWSM = true;
    xwayland.enable = true;
  };

  # Login: greetd + tuigreet, which lists "Hyprland (uwsm-managed)".
  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      command = builtins.concatStringsSep " " [
        "${pkgs.tuigreet}/bin/tuigreet"
        "--time"
        "--asterisks"
        "--remember"
        "--remember-session"
        "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
      ];
    };
  };

  # Screen locker needs its own PAM entry.
  programs.hyprlock.enable = true;
  security.pam.services.hyprlock.enableGnomeKeyring = true;

  xdg.portal = {
    enable = true;
    # Hyprland's own portal is added by programs.hyprland; GTK covers file
    # pickers and settings.
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  # Services the Wayle bar/dashboard modules talk to.
  services.upower.enable = true; # battery
  services.power-profiles-daemon.enable = true; # power profiles
  hardware.bluetooth.enable = true;
  hardware.i2c.enable = true; # ddcutil: external monitor brightness
  services.blueman.enable = true; # bluetooth pairing UI
  services.udisks2.enable = true; # USB drive automount (udiskie)
  services.gvfs.enable = true; # trash, network shares, phones in Nautilus
  programs.dconf.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1"; # Electron/Chromium apps (Discord, VS Code...) on Wayland
  };

  environment.systemPackages = with pkgs; [
    wl-clipboard
  ];
}
