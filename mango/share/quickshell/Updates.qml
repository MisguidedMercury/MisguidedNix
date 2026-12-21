import QtQuick
import Quickshell

// Pending-updates pill (UpdateCount: flake inputs that moved upstream),
// hidden at zero. Click updates and rebuilds (asks first); middle click
// re-checks now.
BarModule {
    id: root

    visible: UpdateCount.count > 0
    icon: "󰚰"
    iconColor: Theme.accent
    label: String(UpdateCount.count)

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            UpdateCount.check()
        } else {
            Quickshell.execDetached(["kitty", "-e", Theme.shareDir + "/scripts/nix-updates", "apply"])
        }
    }
}
