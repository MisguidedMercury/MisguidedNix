# System-level pieces for Rust, Flutter and Denial development.
# Per-user tools (Zed, LSPs, SDKs) are in home/development.nix.
{ pkgs, ... }:

{
  # Lets prebuilt toolchains run unpatched: Flutter's downloaded engine
  # artifacts, Android SDK tools, Denial's `tools/denial-pc bootstrap`
  # downloads, and Zed's auto-downloaded language servers.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      zstd
      openssl
      curl
      expat
      fontconfig
      freetype
      glib
      gtk3
      libGL
      libglvnd
      libgbm
      libdrm
      libxkbcommon
      libinput
      libpulseaudio
      wayland
      vulkan-loader
      systemd
      dbus
      pam
      seatd
      libx11
      libxcursor
      libxrandr
      libxi
    ];
  };
}
