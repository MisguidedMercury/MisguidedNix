import QtQuick
import Quickshell

// This output's focused window title after an accent dot, muted so it
// never fights the tags; nothing at all on an empty tag.
Item {
    id: root
    readonly property string titleText: Wm.of(QsWindow.window?.screen?.name ?? "").title
    visible: titleText !== ""
    implicitWidth: visible ? dot.width + 8 + Math.ceil(metrics.advanceWidth) : 0
    implicitHeight: Theme.moduleHeight

    TextMetrics {
        id: metrics
        font: txt.font
        text: root.titleText
    }

    Rectangle {
        id: dot
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(6 * Theme.barScale)
        height: width
        radius: width / 2
        color: Theme.accent
    }

    Txt {
        id: txt
        anchors.left: dot.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.titleText
        color: Qt.alpha(Theme.fg, 0.88)
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
        elide: Text.ElideRight
        Behavior on color { ColorAnimation { duration: 250 } }
    }
}
