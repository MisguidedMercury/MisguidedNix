import QtQuick

// A popup's section heading: small spaced uppercase in the secondary ink
// (the muted one is too faint for text this small, at 11 px it reads at a
// glance). caps: indented to line up with the rows of a settings list group.
Txt {
    property bool caps: false
    color: Theme.inkSecondary
    font.pixelSize: 11
    font.weight: Font.DemiBold
    font.capitalization: Font.AllUppercase
    font.letterSpacing: 1.2
    topPadding: 8
    bottomPadding: 2
    leftPadding: caps ? 6 : 2
}
