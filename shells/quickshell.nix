# Dev shell for the MisguidedMango desktop shell (mango/share/quickshell):
# Quickshell plus Qt's QML tools. Loaded by direnv in mango/ (its .envrc), so
# Zed's terminal and its QML language server see the same tools.
#
#   qs -p mango/share/quickshell        run the bar from the repo (it reloads on save)
#   qmllint / qmlformat <file>.qml      check / format QML
#   mango -p                            check the Mango config
{ pkgs }:

let
  qt = pkgs.qt6;
in
pkgs.mkShell {
  name = "misguidedmango-dev";

  packages = [
    pkgs.quickshell
    qt.qtdeclarative # qmlls, qmllint, qmlformat, qml
    qt.qttools # qdbusviewer and friends
    pkgs.shellcheck # the scripts in mango/share/scripts
    pkgs.jq
  ];

  # Lets qmllint/qmlls find Quickshell's own QML modules (Quickshell,
  # Quickshell.Io, Quickshell.Wayland...) besides Qt's.
  QML_IMPORT_PATH = "${pkgs.quickshell}/${qt.qtbase.qtQmlPrefix}:${qt.qtdeclarative}/${qt.qtbase.qtQmlPrefix}";

  shellHook = ''
    echo "MisguidedMango dev shell: qs, qmlls, qmllint, qmlformat"
  '';
}
