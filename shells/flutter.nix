# Dev shell for Flutter apps targeting Linux desktop (`flutter run -d linux`),
# Android and web. `nix develop ~/Projects/MisguidedNix#flutter`, or put
# `use flake ~/Projects/MisguidedNix#flutter` in a project's .envrc.
{ pkgs }:

pkgs.mkShell {
  name = "flutter-dev";

  nativeBuildInputs = with pkgs; [
    flutter
    jdk17
    clang
    cmake
    ninja
    pkg-config
  ];

  buildInputs = with pkgs; [
    gtk3
    glib
    pcre2
    util-linux
    libselinux
    libsepol
    libthai
    libdatrie
    libxkbcommon
    libepoxy
    libxdmcp
    libxtst
  ];

  CHROME_EXECUTABLE = "${pkgs.chromium}/bin/chromium";
  JAVA_HOME = "${pkgs.jdk17.home}";
}
