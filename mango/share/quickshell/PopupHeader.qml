import QtQuick

// The top of a drop-down: a tile with the popup's glyph (tinted by
// glyphColor), a title and one dimmer line under it, and whatever is
// declared inside (a button, a toggle) at the right edge.
Item {
    id: head
    property string glyph: ""
    property color glyphColor: Theme.accent
    property string title: ""
    property string subtitle: ""
    property color subtitleColor: Theme.inkSecondary
    default property alias actions: slot.data

    width: parent.width
    height: 48

    Rectangle {
        id: tile
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 42
        height: 42
        radius: 12
        color: Qt.alpha(head.glyphColor, 0.14)
        border.width: 1
        border.color: Qt.alpha(head.glyphColor, 0.26)

        Txt {
            mono: true
            anchors.centerIn: parent
            text: head.glyph
            color: head.glyphColor
            font.pixelSize: 20
        }
    }

    Column {
        anchors.left: tile.right
        anchors.leftMargin: 12
        anchors.right: slot.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Txt {
            width: parent.width
            text: head.title
            font.pixelSize: 15
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Txt {
            width: parent.width
            visible: text !== ""
            text: head.subtitle
            color: head.subtitleColor
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }

    Row {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
    }
}
