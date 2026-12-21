import QtQuick

// The settings panel's Appearance tab: how big things are. The popup size
// sizes every popup and menu the shell opens (Popout.qml and the settings
// window itself), not just the bar's; the bar's size sits beside it
// because "make it bigger" is one question, whichever part it's about.
// Each value persists to a state file Theme.qml watches.
Column {
    id: root
    spacing: 14

    Column {
        width: parent.width
        spacing: 3
        Txt {
            text: "Appearance"
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }
        Txt {
            width: parent.width
            wrapMode: Text.Wrap
            text: "Scale menus, popups, and the top bar. If a menu runs past a smaller screen, dial back menus and popups."
            color: Theme.inkSecondary
            font.pixelSize: 12
        }
    }

    Rectangle {
        width: parent.width
        height: sizeCol.implicitHeight + 28
        radius: Theme.radiusInner
        color: Theme.surfaceCard
        border.width: 1
        border.color: Theme.hairline

        Column {
            id: sizeCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 14
            spacing: 14

            SectionLabel { topPadding: 0; text: "Interface Scale" }

            TweakSlider {
                label: "Menus and popups"
                from: 0.8; to: 2.0
                value: Theme.popupUserScale
                isInt: false
                display: v => Math.round(v * 100) + "%"
                // on release: this window is one of the popups it resizes
                live: false
                applyFn: v => Theme.popupUserScale = v
                persistFn: v => Theme.writeState("popup-scale", v)
            }

            Rectangle { width: parent.width; height: 1; color: Theme.hairline }

            TweakSlider {
                label: "Bar size"
                from: 32; to: 72
                value: Theme.barSize
                display: v => Math.max(Math.round(v), Math.round(26 * Theme.autoScale * v / 42) + Theme.edgeInset + 8) + " px"
                applyFn: v => Theme.barSize = v
                persistFn: v => Theme.writeState("bar-size", v)
            }
        }
    }
}
