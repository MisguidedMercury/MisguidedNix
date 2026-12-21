import QtQuick

// Month calendar popup under the clock. Today is highlighted; the chevrons
// or the wheel page months, and clicking the header (or Today, shown once
// you've paged away) jumps back to today.
Popout {
    id: root

    property date shown: new Date()
    readonly property bool isCurrentMonth: {
        const now = new Date()
        return shown.getFullYear() === now.getFullYear() && shown.getMonth() === now.getMonth()
    }

    cardWidth: 304
    cardHeight: 332

    onVisibleChanged: if (visible) shown = new Date()

    component NavBtn: Rectangle {
        property string glyph
        signal clicked()
        width: 28; height: 28; radius: 14
        color: navMa.containsMouse ? Theme.surfaceHover : Theme.surfaceElevated
        border.width: 1
        border.color: navMa.containsMouse ? Theme.hairlineStrong : Theme.hairline
        Behavior on color { ColorAnimation { duration: 120 } }
        Txt {
            mono: true
            anchors.centerIn: parent
            text: parent.glyph
            color: Theme.accent
            font.pixelSize: 16
        }
        MouseArea {
            id: navMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    Column {
        anchors.fill: parent
        spacing: 10

        WheelHandler {
            onWheel: ev => {
                const d = ev.angleDelta.y > 0 ? -1 : ev.angleDelta.y < 0 ? 1 : 0
                if (d !== 0)
                    root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() + d, 1)
            }
        }

        // header: ‹ Month Year › + optional Today chip
        // header: ‹ month year ›
        Item {
            width: parent.width
            height: 32

            NavBtn {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                glyph: "󰅁"
                onClicked: root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() - 1, 1)
            }

            Row {
                anchors.centerIn: parent
                spacing: 8
                Txt {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(root.shown, "MMMM yyyy")
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.shown = new Date()
                    }
                }
                Rectangle {
                    visible: !root.isCurrentMonth
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20
                    width: todayLbl.implicitWidth + 12
                    radius: 10
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Theme.accentBorder
                    Txt {
                        id: todayLbl
                        anchors.centerIn: parent
                        text: "Today"
                        color: Theme.accent
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.shown = new Date()
                    }
                }
            }

            NavBtn {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                glyph: "󰅂"
                onClicked: root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() + 1, 1)
            }
        }

        // elevated calendar grid card
        Rectangle {
            width: parent.width
            height: parent.height - 42
            radius: Theme.radiusInner
            color: Theme.surfaceCard
            border.width: 1
            border.color: Theme.hairline

            Column {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                // weekday header
                Row {
                    width: parent.width
                    Repeater {
                        model: 7
                        Txt {
                            required property int index
                            width: parent.width / 7
                            text: Qt.locale().dayName((Qt.locale().firstDayOfWeek + index) % 7, Locale.ShortFormat)
                            color: Theme.inkMuted
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.capitalization: Font.AllUppercase
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.hairline }

                // day grid
                Grid {
                    id: dayGrid
                    width: parent.width
                    columns: 7

                    Repeater {
                        model: 42

                        Item {
                            id: cell
                            required property int index
                            width: dayGrid.width / 7
                            height: 34

                            readonly property date cellDate: {
                                const first = new Date(root.shown.getFullYear(), root.shown.getMonth(), 1)
                                const offset = (first.getDay() - Qt.locale().firstDayOfWeek + 7) % 7
                                return new Date(first.getFullYear(), first.getMonth(), 1 - offset + index)
                            }
                            readonly property bool inMonth: cellDate.getMonth() === root.shown.getMonth()
                            readonly property bool weekend: cellDate.getDay() === 0 || cellDate.getDay() === 6
                            readonly property bool isToday: {
                                const now = new Date()
                                return cellDate.getFullYear() === now.getFullYear()
                                    && cellDate.getMonth() === now.getMonth()
                                    && cellDate.getDate() === now.getDate()
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 30
                                height: 30
                                radius: 15
                                color: cell.isToday ? Theme.selbg : "transparent"

                                Txt {
                                    mono: true
                                    anchors.centerIn: parent
                                    text: cell.cellDate.getDate()
                                    color: cell.isToday ? Theme.selfg
                                         : !cell.inMonth ? Qt.alpha(Theme.fg, 0.22)
                                         : cell.weekend ? Theme.inkSecondary : Theme.fg
                                    font.pixelSize: 12
                                    font.weight: cell.isToday ? Font.Bold : Font.Medium
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
