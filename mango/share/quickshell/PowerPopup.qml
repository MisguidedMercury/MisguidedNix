import QtQuick
import Quickshell
import Quickshell.Io

// Power menu (Super+x, or the power button in the command menu): lock,
// screen off, log out, reboot, shut down, as a row of cards. Arrows,
// h/j/k/l or Tab pick, Enter runs, or press the card's letter. The three
// that end the session want a second press: the first turns the card red,
// and it disarms after a few seconds.
Popout {
    id: root
    ipcNames: ["power"]

    property int selected: 0
    property int armed: -1

    readonly property var actions: [
        { key: "l", icon: "󰌾", label: "Lock",
          run: () => Quickshell.execDetached([Theme.shareDir + "/scripts/lock"]) },
        { key: "o", icon: "󰌢", label: "Screen off",
          run: () => Quickshell.execDetached([Theme.shareDir + "/scripts/screen-off"]) },
        { key: "e", icon: "󰍃", label: "Log out", confirm: "Log out?",
          run: () => Wm.logout() },
        // a refusal (an upgrade holding an inhibitor, another user logged
        // in) is shown, never overridden with -i: systemctl's error names
        // what is holding it
        { key: "r", icon: "󰜉", label: "Reboot", confirm: "Reboot?",
          run: () => Quickshell.execDetached(["sh", "-c",
              "err=$(systemctl reboot 2>&1) || " +
              "notify-send -a quickshell -u critical 'Reboot failed' \"$err\""]) },
        { key: "s", icon: "󰐥", label: "Shut down", confirm: "Shut down?",
          run: () => Quickshell.execDetached(["sh", "-c",
              "err=$(systemctl poweroff 2>&1) || " +
              "notify-send -a quickshell -u critical 'Shut down failed' \"$err\""]) }
    ]

    centered: true
    cardWidth: 590
    cardHeight: col.implicitHeight + 2 * cardPadding

    onVisibleChanged: {
        if (!visible)
            return
        selected = 0
        armed = -1
        // after Popout's own focus grab on open
        Qt.callLater(() => keys.forceActiveFocus())
    }

    function move(d) {
        armed = -1
        selected = (selected + d + actions.length) % actions.length
    }

    function activate(i) {
        const a = actions[i]
        selected = i
        if (a.confirm && armed !== i) {
            armed = i
            disarm.restart()
            return
        }
        armed = -1
        root.visible = false
        a.run()
    }

    Timer {
        id: disarm
        interval: 4000
        onTriggered: root.armed = -1
    }

    Item {
        id: keys
        focus: true

        Keys.onPressed: event => {
            const k = event.key
            if (k === Qt.Key_Left || k === Qt.Key_Up || k === Qt.Key_H || k === Qt.Key_K)
                root.move(-1)
            else if (k === Qt.Key_Right || k === Qt.Key_Down || k === Qt.Key_L || k === Qt.Key_J || k === Qt.Key_Tab)
                root.move(1)
            else if (k === Qt.Key_Backtab)
                root.move(-1)
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
                root.activate(root.selected)
            else if (k === Qt.Key_Escape && root.armed >= 0)
                root.armed = -1
            else {
                const i = root.actions.findIndex(a => a.key === event.text.toLowerCase())
                // unhandled (a plain Escape) goes on to Popout, which closes
                if (i < 0) {
                    event.accepted = false
                    return
                }
                root.activate(i)
            }
            event.accepted = true
        }
    }

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 12

        Row {
            id: tileRow
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Repeater {
                model: root.actions

                Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool isArmed: root.armed === index
                    readonly property bool isSel: root.selected === index
                    readonly property bool danger: !!modelData.confirm

                    width: 103
                    height: 112
                    radius: 14
                    color: isArmed ? Theme.red
                         : isSel ? Theme.surfaceHover : Theme.surfaceCard
                    border.width: isSel || isArmed ? 1.5 : 1
                    border.color: isArmed ? Theme.red
                                : isSel ? (danger ? Qt.alpha(Theme.red, 0.65) : Theme.accentBorder)
                                : Theme.hairline
                    scale: tileMa.pressed ? 0.96 : 1

                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on border.color { ColorAnimation { duration: 140 } }
                    Behavior on scale { NumberAnimation { duration: 80 } }

                    // the card's letter; once armed, the line under the row
                    // says what the second press needs
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 7
                        width: 18; height: 18; radius: 5
                        color: card.isArmed ? Qt.alpha(Theme.bg, 0.22) : Theme.surfaceElevated
                        Txt {
                            mono: true
                            anchors.centerIn: parent
                            text: card.modelData.key.toUpperCase()
                            color: card.isArmed ? Theme.bg : Theme.inkMuted
                            font.pixelSize: 9
                            font.weight: Font.DemiBold
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 4
                        spacing: 10

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 46; height: 46; radius: 23
                            color: card.isArmed ? Qt.alpha(Theme.bg, 0.2)
                                 : card.danger ? Qt.alpha(Theme.red, 0.14)
                                 : Theme.accentSoft

                            Txt {
                                mono: true
                                anchors.centerIn: parent
                                text: card.modelData.icon
                                color: card.isArmed ? Theme.bg
                                     : card.danger ? Theme.red : Theme.accent
                                font.pixelSize: 21
                            }
                        }

                        Txt {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: card.isArmed ? card.modelData.confirm : card.modelData.label
                            color: card.isArmed ? Theme.bg : Theme.fg
                            font.pixelSize: 12
                            font.weight: card.isArmed || card.isSel ? Font.DemiBold : Font.Medium
                        }
                    }

                    MouseArea {
                        id: tileMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: if (root.armed !== card.index) root.selected = card.index
                        onClicked: root.activate(card.index)
                    }
                }
            }
        }

        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.armed >= 0
                  ? "Press " + root.actions[root.armed].key.toUpperCase() + " or Enter again to confirm · Esc cancels"
                  : "← → select · Enter run · press key letter · Esc close"
            color: root.armed >= 0 ? Theme.red : Theme.inkMuted
            font.pixelSize: 11
            font.weight: root.armed >= 0 ? Font.Medium : Font.Normal
        }
    }
}
