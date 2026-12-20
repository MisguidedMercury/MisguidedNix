{ pkgs, ... }:

{
  # Audio / Printing / Bluetooth
  services.printing.enable = true;
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
  hardware.bluetooth.enable = true;

  # Denial's Settings reads these for battery and power-profile controls.
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  programs.steam.enable = true;

  # Zed opens text and source files system-wide. This is /etc/xdg/mimeapps.list,
  # so the Denial "Default applications" plugin can still override it per user.
  xdg.mime.defaultApplications =
    let
      zed = "dev.zed.Zed.desktop";
    in
    {
      "text/plain" = zed;
      "text/markdown" = zed;
      "text/x-csrc" = zed;
      "text/x-chdr" = zed;
      "text/x-c++src" = zed;
      "text/x-python" = zed;
      "text/x-shellscript" = zed;
      "text/rust" = zed;
      "text/x-rust" = zed;
      "text/x-dart" = zed;
      "text/x-nix" = zed;
      "application/json" = zed;
      "application/toml" = zed;
      "application/x-yaml" = zed;
      "application/x-shellscript" = zed;
      "inode/directory" = "org.gnome.Nautilus.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "text/html" = "firefox.desktop";
    };

  environment.systemPackages = with pkgs; [
    # General utilities
    fastfetch
    git
    unzip
    unrar
    protonplus
    discord
    mediawriter # Fedora Media Writer (replaces Popsicle)
    firefox

    # Desktop basics COSMIC used to provide
    kitty # Denial themes Kitty's glass opacity (Settings -> Appearance -> Theme)
    nautilus
    loupe
  ];
}
