import QtQuick

// A pill button: text with an optional leading glyph, a soft fill and
// hairline that lift on hover, activeColor while active. Callers pass their
// own size and colors. allowed: false dims it and ignores clicks. padding
// is added to the text and glyph width.
Rectangle {
    id: btn
    property string text: ""
    property string glyph: ""
    property bool active: false
    property bool allowed: true
    property bool bold: active
    property int fontSize: 11
    property int glyphSize: 13
    property int padding: 20
    property int spacing: 6
    property int fadeMs: 130
    property color restColor: Theme.surfaceElevated
    property color hoverColor: Theme.surfaceHover
    property color activeColor: Theme.accent
    property color activeHoverColor: Qt.lighter(activeColor, 1.08)
    property color ink: active ? Theme.bg : Qt.alpha(Theme.fg, 0.88)
    property color glyphInk: active ? Theme.bg : Theme.accent
    readonly property bool hovered: btnMa.containsMouse && allowed
    signal clicked()

    implicitWidth: btnText.implicitWidth + (glyph !== "" ? glyphText.implicitWidth + spacing : 0) + padding
    implicitHeight: 28
    radius: Theme.radiusChip
    opacity: allowed ? 1 : 0.35
    color: active ? (hovered ? activeHoverColor : activeColor)
         : hovered ? hoverColor : restColor
    border.width: 1
    border.color: active ? "transparent"
                : hovered ? Theme.hairlineStrong : Theme.hairline
    scale: btnMa.pressed && allowed ? 0.96 : 1

    Behavior on color { enabled: btn.fadeMs > 0; ColorAnimation { duration: btn.fadeMs } }
    Behavior on border.color { enabled: btn.fadeMs > 0; ColorAnimation { duration: btn.fadeMs } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

    Row {
        anchors.centerIn: parent
        spacing: btn.spacing
        Txt {
            id: glyphText
            mono: true
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.glyph !== ""
            text: btn.glyph
            color: btn.glyphInk
            font.pixelSize: btn.glyphSize
        }
        Txt {
            id: btnText
            anchors.verticalCenter: parent.verticalCenter
            text: btn.text
            color: btn.ink
            font.pixelSize: btn.fontSize
            font.weight: btn.bold ? Font.DemiBold : Font.Medium
        }
    }
    MouseArea {
        id: btnMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: btn.allowed ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (btn.allowed) btn.clicked()
    }
}
