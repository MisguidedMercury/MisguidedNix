import QtQuick

// Base pill for bar modules: optional nerd-font icon + label, a hover
// lift, click/scroll signals. accentPill tints it (the launcher, a running
// focus timer). Extra content can be added as children.
Rectangle {
    id: root

    property string icon: ""
    // a warning pill: red fill, icon and label in the background color
    property bool alert: false
    property bool accentPill: false
    property color iconColor: alert ? Theme.bg : Theme.accent
    // the icon's font; a module can set its own
    property string iconFont: Theme.fontFamily
    property string label: ""
    property color labelColor: alert ? Theme.bg : Theme.fg
    property bool labelMono: false
    property bool interactive: true
    readonly property bool hovered: mouse.containsMouse

    // No hover-expanding labels: the right cluster is right-anchored, so
    // a module growing on hover shifts its neighbors out from under the
    // cursor mid-aim. Labels are static or event-flashed (Volume) only;
    // details live in each module's popup/app.

    // progress underline along the pill bottom: 0..1 shows it, negative hides
    property real progress: -1

    signal clicked(var mouse)
    signal scrolled(int dir)

    default property alias extraContent: row.data

    implicitHeight: Theme.moduleHeight
    implicitWidth: row.implicitWidth + Math.round(18 * Theme.barScale)
    radius: Math.round(height / 2)
    color: alert ? Theme.red
         : accentPill ? (mouse.containsMouse && interactive ? Qt.alpha(Theme.accent, 0.28) : Theme.accentSoft)
         : mouse.containsMouse && interactive ? Qt.alpha(Theme.fg, 0.12) : Qt.alpha(Theme.fg, 0.05)
    border.width: alert ? 0 : 1
    border.color: accentPill ? (mouse.containsMouse ? Theme.accentBorder : Qt.alpha(Theme.accent, 0.24))
                : mouse.containsMouse && interactive ? Theme.hairlineStrong : Qt.alpha(Theme.fg, 0.07)
    // tactile press feedback — slow-starting apps otherwise make a click
    // feel like it didn't register
    scale: mouse.pressed && interactive ? 0.93 : 1

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on border.color { ColorAnimation { duration: 140 } }
    Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(6 * Theme.barScale)

        Text {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: root.iconColor
            font.family: root.iconFont
            font.pixelSize: Theme.iconSize
            Behavior on color { ColorAnimation { duration: 220 } }
        }

        Txt {
            mono: root.labelMono
            visible: root.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.labelColor
            font.pixelSize: Theme.fontSize
            font.weight: root.alert ? Font.DemiBold : Font.Medium
            Behavior on color { ColorAnimation { duration: 220 } }
        }
    }

    Rectangle {
        visible: root.progress >= 0
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: Math.round(height * 2)
        anchors.bottomMargin: 2
        height: 2
        radius: 1
        width: Math.min(Math.max(root.progress, 0), 1) * (parent.width - Math.round(height * 4))
        color: Theme.accent
        opacity: 0.95
        Behavior on width { NumberAnimation { duration: 300 } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => root.clicked(m)
        onWheel: w => root.scrolled(w.angleDelta.y > 0 ? 1 : -1)
    }
}
