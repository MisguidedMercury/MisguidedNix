import QtQuick
import Quickshell

// Date + 12-hour time (the time in the mono font), with a calendar on click.
BarModule {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    onClicked: calendar.toggle()

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(7 * Theme.barScale)

        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd, MMM d")
            color: Theme.inkSecondary
            font.pixelSize: Theme.fontSize
            font.weight: Font.Medium
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(3 * Theme.barScale)
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.fg, 0.28)
        }

        Txt {
            mono: true
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "h:mm AP")
            color: Theme.fg
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }
    }

    LazyPopout {
        id: calendar
        anchorItem: root
        CalendarPopup { anchorItem: root }
    }
}
