import QtQuick
import Quickshell
import Quickshell.Wayland

// Shared shell for every bar popup: a transparent layer-shell overlay (the
// click catcher) with the card under its bar item. A click outside the
// card or Escape closes it, and opening one closes any other
// (BarIpc.popupOpened). A drop-down's overlay starts below the bar, so a
// click on another module switches popups in one click; centered ones
// cover the whole output and dim it. It takes exclusive keyboard focus
// only while visible; an xdg-popup off a layer-shell panel never gets key
// events, so this is a layer surface, not a PopupWindow.
PanelWindow {
    id: root
    function takeFocus() { inner.forceActiveFocus() }

    property Item anchorItem
    property real cardWidth: 300
    property real cardHeight: 300
    readonly property real cardPadding: 16
    // right-edge panel mode (control center) instead of centered-under-anchor
    property bool alignRight: false
    // floating in the middle of the output instead: for popups summoned
    // from the keyboard (keybinds, power) rather than from a bar module
    property bool centered: false

    default property alias content: inner.data

    // the whole card scales (Theme.popupScale), so popups lay themselves
    // out at 1080p sizes; these are the output's size in those units, for
    // popups that size themselves to the screen (keybinds, launcher)
    readonly property real s: Theme.popupScale
    readonly property real fitWidth: (screen ? screen.width : 1920) / s
    readonly property real fitHeight: (screen ? screen.height : 1080) / s

    visible: false
    color: "transparent"

    // the output whose bar owns the anchor item
    screen: (anchorItem && anchorItem.QsWindow.window) ? anchorItem.QsWindow.window.screen : null
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: root.centered || Theme.barHidden ? 0 : Theme.effectiveBarHeight
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-popup"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // `qs ipc call <name> toggle`: BarIpc passes the call to every screen's
    // copy of this popup; the one on the focused output answers. Popups
    // with more verbs than toggle replace ipc().
    property var ipcNames: []
    readonly property bool onFocusedOutput: !screen || Wm.monitor === "" || screen.name === Wm.monitor
    // toggle, or open / close outright (scripts that must not guess)
    function ipc(fn, arg) {
        if (fn === "toggle") visible = !visible
        else if (fn === "open") visible = true
        else if (fn === "close") visible = false
    }
    Connections {
        target: BarIpc
        function onPopupOpened(who) {
            if (who !== root && root.visible)
                root.visible = false
        }
    }
    Connections {
        target: BarIpc
        enabled: root.ipcNames.length > 0
        function onCall(target, fn, arg) {
            if (root.ipcNames.indexOf(target) >= 0 && root.onFocusedOutput)
                root.ipc(fn, arg, target)
        }
    }

    // where the anchor sits on its own output: mapToGlobal answers in the
    // layout's coordinates, which include the output's position, and this
    // overlay covers one output, so its origin comes off
    property real ax: 0
    property real ay: 0

    onVisibleChanged: {
        if (visible) {
            BarIpc.closePopups(root)
            if (anchorItem) {
                const p = anchorItem.mapToGlobal(0, 0)
                ax = p.x - (screen ? screen.x : 0)
                ay = p.y - (screen ? screen.y : 0)
            }
            inner.forceActiveFocus()
            enterAnim.restart()
        }
    }

    // subtle backdrop scrim for centered modal popups (launcher, clipboard, power)
    Rectangle {
        anchors.fill: parent
        color: root.centered ? Qt.rgba(0, 0, 0, 0.34) : "transparent"
        // catcher: any click outside the card closes
        MouseArea {
            anchors.fill: parent
            onClicked: root.visible = false
        }
    }

    Rectangle {
        id: card

        // placed by its on-screen (scaled) size
        readonly property real vw: width * root.s
        readonly property real vh: height * root.s
        scale: root.s
        transformOrigin: Item.TopLeft

        x: root.alignRight ? root.width - vw - Theme.edgeInset
         : root.centered ? Math.round((root.width - vw) / 2)
         : Math.min(Math.max(root.ax + (root.anchorItem?.width ?? 0) / 2 - vw / 2, Theme.edgeInset),
                    root.width - vw - Theme.edgeInset)
        y: root.centered ? Math.round((root.height - vh) / 2)
         : Theme.edgeInset

        transform: [
            Translate { id: slide; y: 0 },
            Scale {
                id: popScale
                origin.x: card.width / 2
                origin.y: root.centered ? card.height / 2 : 0
                xScale: 1
                yScale: 1
            }
        ]

        ParallelAnimation {
            id: enterAnim
            NumberAnimation { target: slide; property: "y"; from: root.centered ? 6 : -8; to: 0
                              duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: popScale; property: "xScale"; from: 0.97; to: 1.0
                              duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: popScale; property: "yScale"; from: 0.97; to: 1.0
                              duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                              duration: 150; easing.type: Easing.OutQuad }
        }

        width: root.cardWidth
        height: root.cardHeight
        // Centered popups (launcher, keybinds, power) take an accent border
        // at the border-width slider's width; drop-downs a thin hairline,
        // and frost over the desktop while blur is on.
        radius: Theme.radiusCard
        color: !root.centered && Wm.blur ? Qt.alpha(Theme.bg, 0.85) : Qt.alpha(Theme.bg, 0.95)
        border.width: root.centered ? Math.max(1, Wm.borderpx) : 1
        border.color: root.centered ? Qt.alpha(Theme.accent, 0.55) : Qt.alpha(Theme.fg, 0.14)

        Behavior on color { ColorAnimation { duration: 250 } }

        // subtle top-edge glass sheen
        Rectangle {
            anchors.top: parent.top
            anchors.topMargin: 1
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: parent.radius
            anchors.rightMargin: parent.radius
            height: 1
            color: Theme.sheen
        }

        // swallow card clicks so they don't fall through to the catcher
        MouseArea { anchors.fill: parent }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: root.cardPadding
            focus: true
            Keys.onEscapePressed: root.visible = false
        }
    }
}
