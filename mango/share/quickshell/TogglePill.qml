import QtQuick

// Toggle pill for the tweaks grids: filled = on, click runs modelData.run.
// Width defaults to a 2-column grid; override it for other grids.
Rectangle {
    id: pill
    required property var modelData
    readonly property bool on: modelData.active === true

    width: (parent.width - 8) / 2
    height: 42
    radius: Theme.radiusInner
    color: on ? Theme.selbg
         : pillMa.containsMouse ? Theme.surfaceHover : Theme.surfaceElevated
    border.width: 1
    border.color: on ? "transparent"
                : pillMa.containsMouse ? Theme.hairlineStrong : Theme.hairline
    scale: pillMa.pressed ? 0.97 : 1

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on border.color { ColorAnimation { duration: 140 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

    Row {
        anchors.centerIn: parent
        spacing: 7

        Txt {
            mono: true
            anchors.verticalCenter: parent.verticalCenter
            text: pill.modelData.icon
            color: pill.on ? Theme.selfg : Theme.accent
            font.pixelSize: 15
            Behavior on color { ColorAnimation { duration: 200 } }
        }
        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.modelData.label
            color: pill.on ? Theme.selfg : Qt.alpha(Theme.fg, 0.9)
            font.pixelSize: 12
            font.weight: pill.on ? Font.DemiBold : Font.Medium
        }
    }

    MouseArea {
        id: pillMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.modelData.run()
        // the wheel stops here, so the pane doesn't scroll under the pill
        onWheel: {}
    }
}
