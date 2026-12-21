import QtQuick
import Quickshell

// System numbers on the bar: CPU / RAM / root fs ("/" is the mountpoint),
// plus battery on laptops. CPU and RAM go yellow when they run high, all
// three red past 90%. Left click opens the "what's using it" card
// (MetricsPopup), right click goes straight to btop.
BarModule {
    id: root

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) {
            card.close()
            Quickshell.execDetached(["sh", "-c",
                "command -v btop >/dev/null && exec kitty -e btop || " +
                "notify-send -a quickshell 'btop is missing' 'add it to home/mango.nix in MisguidedNix'"])
        } else if (mouse.button === Qt.LeftButton) {
            card.toggle()
        }
    }

    LazyPopout {
        id: card
        anchorItem: root
        ipcNames: ["metrics"]
        MetricsPopup { anchorItem: root }
    }

    // dim dot — keeps "RAM 15% / 19%" from scanning as a fraction
    component Sep: Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(3 * Theme.barScale)
        height: width
        radius: width / 2
        color: Qt.alpha(Theme.fg, 0.22)
    }

    component Seg: Row {
        property string tag: ""
        property string icon: ""
        property color tagColor: Theme.inkMuted
        property string value
        property color valueColor: Theme.fg
        spacing: Math.round(4 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Txt {
            mono: true
            visible: parent.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: parent.icon
            color: parent.tagColor
            font.pixelSize: Theme.iconSize
            Behavior on color { ColorAnimation { duration: 220 } }
        }
        Txt {
            visible: parent.tag !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: parent.tag
            color: parent.tagColor
            font.pixelSize: Math.round(10 * Theme.barScale)
            font.weight: Font.DemiBold
            font.letterSpacing: 0.4
            Behavior on color { ColorAnimation { duration: 220 } }
        }
        Txt {
            mono: true
            anchors.verticalCenter: parent.verticalCenter
            text: parent.value
            color: parent.valueColor
            font.pixelSize: Theme.fontSize
            font.weight: Font.Medium
            Behavior on color { ColorAnimation { duration: 220 } }
        }
    }

    // one Row child so segment spacing is ours, not BarModule's tighter default
    Row {
        spacing: Math.round(8 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Seg {
            tag: "CPU"
            tagColor: Sys.cpu > 90 ? Theme.red : Sys.cpu > 75 ? Theme.yellow : Theme.inkMuted
            value: Sys.cpu + "%"
            valueColor: Sys.cpu > 90 ? Theme.red : Sys.cpu > 75 ? Theme.yellow : Theme.fg
        }
        Sep {}
        Seg {
            tag: "RAM"
            tagColor: Sys.mem > 90 ? Theme.red : Sys.mem > 80 ? Theme.yellow : Theme.inkMuted
            value: Sys.mem + "%"
            valueColor: Sys.mem > 90 ? Theme.red : Sys.mem > 80 ? Theme.yellow : Theme.fg
        }
        Sep {}
        Seg {
            tag: "/"
            tagColor: Sys.disk > 90 ? Theme.red : Theme.inkMuted
            value: Sys.disk + "%"
            valueColor: Sys.disk > 90 ? Theme.red : Theme.fg
        }
        Sep { visible: Sys.hasBattery }
        Seg {
            visible: Sys.hasBattery
            icon: Sys.batteryCharging ? "󰂄"
                : Sys.battery < 15 ? "󰁺"
                : Sys.battery < 40 ? "󰁼"
                : Sys.battery < 80 ? "󰁾"
                : "󰁹"
            tagColor: Sys.batteryCharging ? Theme.green
                : Sys.battery < 15 ? Theme.red
                : Sys.battery < 40 ? Theme.yellow
                : Theme.green
            value: Math.round(Sys.battery) + "%"
            valueColor: !Sys.batteryCharging && Sys.battery < 15 ? Theme.red : Theme.fg
        }
    }
}
