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

  programs.steam.enable = true;

  # Zed opens text and source files system-wide (/etc/xdg/mimeapps.list; a
  # per-user choice in ~/.config/mimeapps.list still wins). Thunar opens
  # folders and Loupe images.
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
      "inode/directory" = "thunar.desktop";
      "image/png" = "org.gnome.Loupe.desktop";
      "image/jpeg" = "org.gnome.Loupe.desktop";
      "image/webp" = "org.gnome.Loupe.desktop";
      "image/gif" = "org.gnome.Loupe.desktop";
      "image/avif" = "org.gnome.Loupe.desktop";
      "image/svg+xml" = "org.gnome.Loupe.desktop";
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

    # Desktop basics (Thunar comes from hosts/common/mango.nix)
    kitty # terminal; MisguidedMango gives it its own config and colors
    loupe # image viewer
  ];
}
