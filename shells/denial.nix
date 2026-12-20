# Dev shell for Denial (Rust compositor + Flutter/Dart shell), Droidloom and
# Denial plugins. Mirrors the native inputs of Denial's own nix/compositor.nix.
{ pkgs }:

pkgs.mkShell {
  name = "denial-dev";

  nativeBuildInputs = with pkgs; [
    rustup # honours Denial's rust-toolchain.toml (1.98 + clippy/rustfmt)
    pkg-config
    clang
    mold
    cmake
    ninja
    python3
    git
    jq
    yq-go
    flutter # Dart/Flutter tooling for the shell and plugins
  ];

  buildInputs = with pkgs; [
    libglvnd
    libgbm
    libdrm
    libinput
    seatd
    libxkbcommon
    pam
    libpulseaudio
    ddcutil
    systemd
    wayland
    wayland-protocols
    polkit
    glib
    fontconfig
    freetype
    vulkan-loader
    vulkan-headers
    mesa
    pipewire
    dbus
    gtk3
  ];

  # dlopen()ed at runtime by the compositor (EGL, Vulkan, PAM, PulseAudio).
  LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath (
    with pkgs;
    [
      libglvnd
      vulkan-loader
      pam
      libpulseaudio
      wayland
      libxkbcommon
    ]
  );

  LIBCLANG_PATH = "${pkgs.llvmPackages.libclang.lib}/lib";

  shellHook = ''
    export PATH="$HOME/.cargo/bin:$PATH"
  '';
}
