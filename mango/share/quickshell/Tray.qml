import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// StatusNotifierItem tray (SNI over DBus).
// Left click activates, middle click is the item's secondary action, right
// click opens the item's menu.
Rectangle {
    id: root

    visible: SystemTray.items.values.length > 0
    implicitWidth: trayRow.implicitWidth + Math.round(12 * Theme.barScale)
    implicitHeight: Theme.moduleHeight
    radius: Math.round(height / 2)
    color: Qt.alpha(Theme.fg, 0.05)
    border.width: 1
    border.color: Qt.alpha(Theme.fg, 0.07)

    Row {
        id: trayRow
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: SystemTray.items

            Rectangle {
                id: trayBg
                required property SystemTrayItem modelData
                width: Math.round(24 * Theme.barScale)
                height: Theme.moduleHeight
                radius: Math.round(height / 2)
                color: trayItem.containsMouse ? Qt.alpha(Theme.fg, 0.11) : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Math.round(15 * Theme.barScale)
                    source: trayBg.modelData.icon
                }

                QsMenuAnchor {
                    id: menuAnchor
                    menu: trayBg.modelData.menu
                    anchor.item: trayItem
                    anchor.rect.y: trayItem.height + 8
                }

                MouseArea {
                    id: trayItem
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: m => {
                        if (m.button === Qt.LeftButton)
                            trayBg.modelData.activate()
                        else if (m.button === Qt.MiddleButton)
                            trayBg.modelData.secondaryActivate()
                        else if (trayBg.modelData.hasMenu)
                            menuAnchor.open()
                    }
                }
            }
        }
    }
}
