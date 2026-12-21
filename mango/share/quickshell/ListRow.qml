import QtQuick

// A popup list row: glyph column and label, a hover lift, activeColor
// while active (with an accent bar at the left edge when that fill is
// see-through). check: the glyph turns into a check mark while active.
Rectangle {
    id: row
    property string glyph: ""
    property string text: ""
    property bool active: false
    property bool check: false
    property bool pointer: true
    property int glyphSize: 14
    property int fontSize: 12
    property int glyphWidth: 18
    property int leftMargin: 12
    property color activeColor: Theme.accentSoft
    property color hoverColor: Theme.surfaceElevated
    property color glyphInk: active ? Theme.accent : Theme.inkSecondary
    property color ink: active ? Theme.fg : Qt.alpha(Theme.fg, 0.88)
    signal clicked()

    width: parent.width
    implicitHeight: 36
    radius: 10
    color: active ? activeColor : rowMa.containsMouse ? hoverColor : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    // subtle active accent bar on the left when active uses a translucent fill
    Rectangle {
        visible: row.active && row.activeColor.a < 0.8
        anchors.left: parent.left
        anchors.leftMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: parent.height * 0.45
        radius: 1.5
        color: Theme.accent
    }

    Txt {
        id: rowGlyph
        mono: true
        anchors.left: parent.left
        anchors.leftMargin: row.leftMargin
        anchors.verticalCenter: parent.verticalCenter
        width: row.glyphWidth > 0 ? row.glyphWidth : implicitWidth
        horizontalAlignment: Text.AlignHCenter
        text: row.check && row.active ? "󰄬" : row.glyph
        color: row.glyphInk
        font.pixelSize: row.glyphSize
    }
    Txt {
        anchors.left: rowGlyph.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: row.text
        elide: Text.ElideRight
        color: row.ink
        font.pixelSize: row.fontSize
        font.weight: row.active ? Font.DemiBold : Font.Normal
    }
    MouseArea {
        id: rowMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: row.pointer ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: row.clicked()
    }
}
