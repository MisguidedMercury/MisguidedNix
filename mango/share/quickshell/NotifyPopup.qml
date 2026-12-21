import QtQuick
import Quickshell
import Quickshell.Io

// Recent notifications from dunst's history: urgency stripes,
// hover-dismiss, clear-all. The bell (right-click, its own copy) and the
// command menu (the `notifications` ipc name) open it; DND itself stays on
// the bell's left click.
Popout {
    id: root

    cardWidth: 364
    cardHeight: Math.min(54 + 2 * cardPadding + (notifs.length > 0 ? 10 + list.contentHeight : 0), 460)

    property var notifs: []
    property real uptimeSecs: 0

    onVisibleChanged: if (visible) refresh()

    function refresh() {
        uptimeFile.reload()
        histProc.running = false
        histProc.running = true
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: root.uptimeSecs = parseFloat(text().split(" ")[0]) || 0
    }

    property string _hist: ""
    Process {
        id: histProc
        command: ["dunstctl", "history"]
        stdout: SplitParser {
            onRead: line => root._hist += line
        }
        onRunningChanged: {
            if (running) root._hist = ""
            else root.parseHistory(root._hist)
        }
    }

    function parseHistory(txt) {
        try {
            const j = JSON.parse(txt)
            const arr = (j.data && j.data[0]) ? j.data[0] : []
            const out = []
            for (const n of arr) {
                out.push({
                    nid: n.id?.data ?? 0,
                    app: n.appname?.data ?? "",
                    summary: n.summary?.data ?? "",
                    body: String(n.body?.data ?? "").replace(/<[^>]*>/g, ""),
                    urgency: n.urgency?.data ?? "NORMAL",
                    ts: (n.timestamp?.data ?? 0) / 1000000
                })
            }
            notifs = out.slice(0, 12)
        } catch (e) {
            notifs = []
        }
    }

    function age(ts) {
        const d = Math.max(0, uptimeSecs - ts)
        if (d < 60) return "now"
        if (d < 3600) return Math.floor(d / 60) + "m"
        if (d < 86400) return Math.floor(d / 3600) + "h"
        return Math.floor(d / 86400) + "d"
    }

    Timer {
        id: reHist
        interval: 250
        onTriggered: {
            histProc.running = false
            histProc.running = true
        }
    }

    // header: the bell, how many were missed, clear all
    PopupHeader {
        id: header
        anchors.top: parent.top
        glyph: root.notifs.length > 0 ? "󰂚" : "󰂜"
        glyphColor: root.notifs.length > 0 ? Theme.accent : Theme.inkMuted
        title: "Notifications"
        subtitle: root.notifs.length === 0 ? "All caught up" : root.notifs.length + " recent"

        Btn {
            visible: root.notifs.length > 0
            glyph: "󰎟"
            text: "Clear all"
            padding: 20
            onClicked: {
                Quickshell.execDetached(["dunstctl", "history-clear"])
                reHist.restart()
            }
        }
    }

    Flickable {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: 10
        anchors.bottom: parent.bottom
        contentHeight: notifCol.implicitHeight
        clip: true

        Column {
            id: notifCol
            width: parent.width
            spacing: 8

            Repeater {
                model: root.notifs

                Rectangle {
                    id: ncard
                    required property var modelData
                    readonly property bool hovered: cardMa.containsMouse || disMa.containsMouse
                    width: notifCol.width
                    height: content.implicitHeight + 18
                    radius: Theme.radiusInner
                    color: hovered ? Theme.surfaceElevated : Theme.surfaceCard
                    border.width: 1
                    border.color: hovered ? Theme.hairlineStrong : Theme.hairline
                    Behavior on color { ColorAnimation { duration: 120 } }

                    // background hover tracker sits below the dismiss button
                    MouseArea {
                        id: cardMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: 8
                        width: 3
                        radius: 1.5
                        color: ncard.modelData.urgency === "CRITICAL" ? Theme.red
                             : ncard.modelData.urgency === "LOW" ? Theme.inkMuted
                             : Theme.accent
                    }

                    Column {
                        id: content
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 18
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Item {
                            width: parent.width
                            height: 16

                            Txt {
                                anchors.left: parent.left
                                anchors.right: meta.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: ncard.modelData.summary
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Row {
                                id: meta
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8

                                Txt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: ncard.modelData.app + " · " + root.age(ncard.modelData.ts)
                                    color: Theme.inkMuted
                                    font.pixelSize: 10
                                }
                                Rectangle {
                                    visible: ncard.hovered
                                    width: 18; height: 18; radius: 9
                                    color: disMa.containsMouse ? Qt.alpha(Theme.red, 0.2) : "transparent"
                                    Txt {
                                        mono: true
                                        anchors.centerIn: parent
                                        text: "󰅖"
                                        color: disMa.containsMouse ? Theme.red : Theme.inkMuted
                                        font.pixelSize: 11
                                    }
                                    MouseArea {
                                        id: disMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Quickshell.execDetached(["dunstctl", "history-rm",
                                                String(ncard.modelData.nid)])
                                            reHist.restart()
                                        }
                                    }
                                }
                            }
                        }

                        Txt {
                            width: parent.width
                            visible: ncard.modelData.body !== ""
                            text: ncard.modelData.body
                            color: Theme.inkSecondary
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
