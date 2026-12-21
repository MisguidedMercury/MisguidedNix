import QtQuick

// NixOS snowflake — the command center, no extra buttons needed:
//   left: app launcher (LauncherPopup; the clipboard popup lives here
//   too) · right: the settings panel's
//   Wallpaper tab · middle: random wallpaper
// Both wallpaper paths re-theme the desktop from the image's palette.
BarModule {
    id: root

    icon: ""  // NixOS snowflake (Font Logos, in Roboto Mono Nerd Font too)
    iconColor: Qt.lighter(Theme.accent, 1.15)
    accentPill: true
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            BarIpc.call("settings", "open", "wallpaper")
        else if (mouse.button === Qt.MiddleButton)
            BarIpc.call("wallpapers", "random", "")
        else
            launcher.toggle()
    }

    LazyPopout {
        id: launcher
        anchorItem: root
        ipcNames: ["launcher"]
        LauncherPopup { anchorItem: root }
    }

    LazyPopout {
        anchorItem: root
        ipcNames: ["clipboard"]
        ClipboardPopup { anchorItem: root }
    }
}
