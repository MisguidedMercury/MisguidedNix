import QtQuick

// Text in the shell's font — what every label in the bar and its popups
// starts from: small, in the foreground color, Inter. mono: true is the
// nerd font, for glyphs, numbers that should line up, and keycaps. Say
// only what differs.
Text {
    property bool mono: false
    color: Theme.fg
    font.family: mono ? Theme.fontFamily : Theme.uiFont
    font.pixelSize: 11
}
