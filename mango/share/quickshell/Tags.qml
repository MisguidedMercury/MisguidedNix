import QtQuick
import Quickshell
import Quickshell.Widgets

// This output's mango tags: focused = wide accent pill, occupied = numbered
// pill (the number alone sets it apart from an empty tag), empty = small dot
// that grows under the pointer; widths and colors animate on every change. With the "Tag
// icons" toggle on, an occupied cell also carries the icons of the apps on
// it (one per app, at most three), so the strip answers "where did I leave
// Firefox" by itself. The Bar tab can limit the empty tags to the first N,
// or hide them all; a tag with windows, the focused tag and urgent ones
// always show, so nothing open goes out of sight.
Item {
    id: strip
    // this bar's output: its tags, not the focused monitor's
    readonly property string mon: QsWindow.window?.screen?.name ?? ""
    readonly property var st: Wm.of(mon)
    readonly property var monApps: Wm.tagApps[mon] ?? ({})
    readonly property int shown: Theme.tagsShown > 0 ? Theme.tagsShown : st.tagCount

    implicitWidth: tagRow.implicitWidth
    implicitHeight: Theme.moduleHeight

    WheelHandler {
        onWheel: ev => Wm.cycleTag(ev.angleDelta.y > 0 ? -1 : 1, strip.mon)
    }

    Row {
        id: tagRow
        spacing: Math.round(3 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: strip.st.tagCount

            Rectangle {
                id: tag
                required property int index
                readonly property bool selected: (strip.st.seltags & (1 << index)) !== 0
                readonly property bool occupied: (strip.st.occtags & (1 << index)) !== 0
                readonly property bool urgent: (strip.st.urgtags & (1 << index)) !== 0
                readonly property var apps: Theme.tagIcons ? (strip.monApps[index] ?? []).slice(0, 3) : []
                readonly property int iconPx: Math.round(14 * Theme.barScale)
                visible: selected || urgent || occupied
                         || (index < strip.shown && !Theme.tagsHideEmpty)

                width: Math.round((selected ? 32 : occupied ? 24 : 16) * Theme.barScale)
                       + apps.length * (iconPx + Math.round(3 * Theme.barScale))
                height: Math.round(24 * Theme.barScale)
                radius: Math.round(height / 2)
                anchors.verticalCenter: parent.verticalCenter
                color: urgent ? Theme.red
                     : selected ? Theme.selbg
                     : occupied ? (tagMa.containsMouse ? Qt.alpha(Theme.fg, 0.16) : Qt.alpha(Theme.fg, 0.09))
                     : tagMa.containsMouse ? Qt.alpha(Theme.fg, 0.08) : "transparent"

                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 160 } }

                SequentialAnimation on opacity {
                    running: tag.urgent
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                    NumberAnimation { to: 0.45; duration: 480; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 1.0; duration: 480; easing.type: Easing.InOutQuad }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: Math.round(3 * Theme.barScale)
                    visible: tag.occupied || tag.selected

                    Txt {
                        mono: true
                        anchors.verticalCenter: parent.verticalCenter
                        text: tag.index + 1
                        color: tag.urgent ? Theme.bg
                             : tag.selected ? Theme.selfg
                             : Qt.alpha(Theme.fg, 0.88)
                        font.pixelSize: Math.round(11 * Theme.barScale)
                        font.weight: tag.selected ? Font.Bold : Font.Medium
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    Repeater {
                        model: tag.apps
                        IconImage {
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: tag.iconPx
                            source: modelData.icon
                            opacity: tag.selected || tag.urgent ? 1 : 0.88
                        }
                    }
                }

                // calm minimal dot for empty tags
                Rectangle {
                    visible: !tag.occupied && !tag.selected
                    anchors.centerIn: parent
                    width: Math.round((tagMa.containsMouse ? 6 : 4) * Theme.barScale)
                    height: width
                    radius: width / 2
                    color: tagMa.containsMouse ? Qt.alpha(Theme.accent, 0.8) : Qt.alpha(Theme.fg, 0.24)
                    Behavior on width { NumberAnimation { duration: 120 } }
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                MouseArea {
                    id: tagMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: m => {
                        if (m.button === Qt.MiddleButton)
                            Wm.sendToTag(tag.index, strip.mon)
                        else
                            Wm.viewTag(tag.index, strip.mon)
                    }
                }
            }
        }
    }
}
