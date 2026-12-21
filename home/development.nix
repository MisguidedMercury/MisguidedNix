# Rust, Flutter and Nix development tools for mercury.
{ pkgs, config, ... }:

{
  home.packages = with pkgs; [
    # Rust (rustup reads each project's rust-toolchain.toml, e.g. Denial's 1.98)
    rustup
    clang
    mold
    pkg-config

    # Flutter / Dart (Flutter 3.50 matches Denial's pinned Flutter generation)
    flutter
    android-studio # Android SDK manager + emulator for Flutter mobile targets
    android-tools # adb / fastboot
    jdk17
    chromium # Flutter web target

    # Nix
    nixd
    nil
    nixfmt
    nix-output-monitor
    nvd

    # CLI utils
    ripgrep
    fd
    jq
    yq-go
    btop
    claude-code
  ];

  home.sessionVariables = {
    CHROME_EXECUTABLE = "${pkgs.chromium}/bin/chromium";
    ANDROID_HOME = "${config.home.homeDirectory}/Android/Sdk";
    JAVA_HOME = "${pkgs.jdk17.home}";
  };

  home.sessionPath = [
    "${config.home.homeDirectory}/.cargo/bin"
    "${config.home.homeDirectory}/.pub-cache/bin"
  ];

  # Projects live here; this repo is ~/Projects/MisguidedNix.
  home.file."Projects/.keep".text = "";
}
