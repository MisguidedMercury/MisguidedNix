import QtQuick

// One key of a chord on a bordered cap, in the mono font. cap: false is
// bare dim text, the "/" between alternatives.
Rectangle {
    property alias text: capText.text
    property bool cap: true
    implicitWidth: capText.implicitWidth + (cap ? 12 : 4)
    implicitHeight: 22
    radius: 6
    color: cap ? Theme.surfaceElevated : "transparent"
    border.width: cap ? 1 : 0
    border.color: Theme.hairlineStrong
    Txt {
        id: capText
        mono: true
        anchors.centerIn: parent
        font.pixelSize: 10
        font.weight: Font.Medium
        color: parent.cap ? Theme.fg : Theme.inkMuted
    }
}
