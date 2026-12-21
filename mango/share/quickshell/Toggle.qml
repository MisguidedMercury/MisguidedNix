import QtQuick

// On/off switch: a pill with a sliding knob. Dimmed while disabled.
Rectangle {
    id: sw
    property bool on: false
    property color onColor: Theme.accent
    signal toggled()

    width: 40
    height: 22
    radius: 11
    color: on ? onColor : Qt.alpha(Theme.fg, 0.12)
    border.width: 1
    border.color: on ? "transparent" : Theme.hairlineStrong
    opacity: enabled ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on border.color { ColorAnimation { duration: 160 } }

    Rectangle {
        x: sw.on ? sw.width - width - 3 : 3
        anchors.verticalCenter: parent.verticalCenter
        width: swMa.pressed ? 18 : 16
        height: 16
        radius: 8
        color: sw.on ? Theme.bg : Qt.alpha(Theme.fg, 0.85)
        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 100 } }
    }
    MouseArea {
        id: swMa
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled()
    }
}
