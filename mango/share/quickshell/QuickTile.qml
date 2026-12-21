import QtQuick

// The command menu's quick-settings tile: glyph in a round badge, name,
// and the state underneath. Accent fill = on, red = alert (a state not to
// forget). Left click runs modelData.run, right click modelData.altFn (a
// fuller tool) when set; modelData.adjust adds − / + after the state.
// fullWidth: the odd last tile, across the row.
Rectangle {
    id: tile
    required property var modelData
    readonly property bool on: modelData.active === true
    readonly property bool alert: modelData.alert === true
    readonly property color ink: alert || on ? Theme.bg : Theme.fg

    property bool fullWidth: false
    width: fullWidth ? parent.width : (parent.width - 8) / 2
    height: 56
    radius: 14
    color: alert ? Theme.red
         : on ? Theme.accent
         : tileMa.containsMouse ? Theme.surfaceHover : Theme.surfaceElevated
    border.width: 1
    border.color: alert || on ? "transparent"
                : tileMa.containsMouse ? Theme.hairlineStrong : Theme.hairline
    scale: tileMa.pressed ? 0.97 : 1

    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

    MouseArea {
        id: tileMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton)
                tile.modelData.altFn?.()
            else
                tile.modelData.run()
        }
    }

    Rectangle {
        id: badge
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 17
        color: tile.alert || tile.on ? Qt.alpha(Theme.bg, 0.18)
             : Qt.alpha(Theme.accent, 0.12)

        Txt {
            mono: true
            anchors.centerIn: parent
            text: tile.modelData.icon
            color: tile.alert || tile.on ? Theme.bg : Theme.accent
            font.pixelSize: 16
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Txt {
            width: parent.width
            text: tile.modelData.name
            color: tile.ink
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        // state, then − / + for tiles that have them (the timer's length)
        Row {
            spacing: 6

            Txt {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.modelData.state
                color: Qt.alpha(tile.ink, tile.alert || tile.on ? 0.82 : 0.58)
                font.pixelSize: 11
            }

            Repeater {
                model: tile.modelData.adjust ? [-1, 1] : []

                Rectangle {
                    id: adj
                    required property int modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    radius: 9
                    color: adjMa.containsMouse ? Qt.alpha(tile.ink, 0.22) : Qt.alpha(tile.ink, 0.10)

                    Txt {
                        mono: true
                        anchors.centerIn: parent
                        text: adj.modelData < 0 ? "−" : "+"
                        color: tile.ink
                        font.pixelSize: 12
                        font.bold: true
                    }
                    MouseArea {
                        id: adjMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tile.modelData.adjust(adj.modelData)
                    }
                }
            }
        }
    }
}
