import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history (Super+v, or Clipboard in the launcher's actions):
// what cliphist recorded (autostart.conf), newest first. Type to search;
// Enter or a click copies the entry again, Del or the row's ✕ removes it,
// Ctrl+Del or Clear all, pressed twice, clears the history. The selected
// entry shows two lines. Images show a thumbnail, decoded once into the
// runtime folder (gone at logout).
Popout {
    id: root
    ipcNames: ["clipboard"]

    property string query: ""
    property int selected: 0
    property bool wipeArmed: false
    property var entries: []  // {line, text, kind: text|link|image, ext}
    property bool loaded: false

    readonly property string thumbDir: Quickshell.env("XDG_RUNTIME_DIR") + "/mango-clipboard"
    readonly property var results: {
        const words = query.toLowerCase().split(/\s+/).filter(w => w !== "")
        return words.length ? entries.filter(e => words.every(w => e.text.toLowerCase().includes(w)))
                            : entries
    }
    onResultsChanged: selected = Math.min(selected, Math.max(results.length - 1, 0))

    centered: true
    cardWidth: 640
    cardHeight: Math.min(540, fitHeight * 0.85)

    onVisibleChanged: {
        if (!visible)
            return
        field.text = ""
        selected = 0
        wipeArmed = false
        reload()
        // after Popout's own focus grab on open
        Qt.callLater(() => field.forceActiveFocus())
    }

    function reload() {
        lister.running = false
        lister.running = true
    }

    // cliphist list: "<id>\t<preview>"; an image previews as
    // "[[ binary data 212 KiB png 1920x1080 ]]"
    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t")
                    if (tab < 0)
                        continue
                    const preview = line.slice(tab + 1)
                    const img = preview.match(/^\[\[ binary data (.+) (\w+) (\d+)x(\d+) \]\]$/)
                    if (img)
                        out.push({ line: line, kind: "image", ext: img[2],
                                   text: "Image · " + img[2] + " " + img[3] + "×" + img[4] + " · " + img[1] })
                    else
                        out.push({ line: line, kind: /^https?:\/\/\S+$/.test(preview.trim()) ? "link" : "text",
                                   text: preview.trim() })
                }
                root.entries = out
                root.loaded = true
            }
        }
    }

    // removing waits for cliphist before the list is read again
    Process {
        id: remover
        onExited: root.reload()
    }

    function copy(e) {
        if (!e) return
        root.visible = false
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode | wl-copy", "sh", e.line])
    }

    function remove(e) {
        if (!e) return
        remover.command = ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "sh", e.line]
        remover.running = true
    }

    function wipe() {
        if (!wipeArmed) {
            wipeArmed = true
            disarm.restart()
            return
        }
        wipeArmed = false
        remover.command = ["sh", "-c", "cliphist wipe; rm -rf \"$1\"", "sh", thumbDir]
        remover.running = true
    }

    Timer {
        id: disarm
        interval: 3000
        onTriggered: root.wipeArmed = false
    }

    function move(d) {
        if (!results.length) return
        selected = Math.max(0, Math.min(results.length - 1, selected + d))
        list.positionViewAtIndex(selected, ListView.Contain)
    }

    Rectangle {
        id: search
        anchors.left: parent.left
        anchors.right: parent.right
        height: 44
        radius: 12
        color: Theme.surfaceElevated
        border.width: 1
        border.color: field.activeFocus ? Theme.accentBorder : Theme.hairlineStrong

        Txt {
            id: searchIcon
            mono: true
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅌"
            color: Theme.accent
            font.pixelSize: 16
        }

        TextInput {
            id: field
            anchors.left: searchIcon.right
            anchors.leftMargin: 12
            anchors.right: clipCount.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.fg
            selectionColor: Qt.alpha(Theme.accent, 0.35)
            font.family: Theme.uiFont
            font.pixelSize: 14
            clip: true
            onTextChanged: root.query = text
            Keys.onPressed: event => {
                const k = event.key
                const ctrl = event.modifiers & Qt.ControlModifier
                if (k === Qt.Key_Down || k === Qt.Key_Tab)
                    root.move(1)
                else if (k === Qt.Key_Up || k === Qt.Key_Backtab)
                    root.move(-1)
                else if (k === Qt.Key_PageDown)
                    root.move(8)
                else if (k === Qt.Key_PageUp)
                    root.move(-8)
                else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                    root.copy(root.results[root.selected])
                else if (k === Qt.Key_Delete && ctrl)
                    root.wipe()
                else if (k === Qt.Key_Delete && cursorPosition === text.length)
                    root.remove(root.results[root.selected])
                else if (k === Qt.Key_Escape && text !== "")
                    text = ""
                else {
                    // typing, and a plain Escape on to Popout (closes)
                    event.accepted = false
                    return
                }
                event.accepted = true
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: field.text === ""
                text: "Search clipboard history…"
                color: Theme.inkMuted
                font: field.font
            }
        }

        Rectangle {
            id: clipCount
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 22
            width: ccTxt.implicitWidth + 14
            radius: 11
            color: Theme.surfaceCard
            Txt {
                id: ccTxt
                mono: true
                anchors.centerIn: parent
                text: root.results.length
                color: Theme.inkMuted
                font.pixelSize: 10
            }
        }
    }

    ListView {
        id: list
        anchors.top: search.bottom
        anchors.topMargin: 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footerBar.top
        anchors.bottomMargin: 12
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: root.results
        currentIndex: root.selected
        highlightFollowsCurrentItem: false

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool current: root.selected === index
            readonly property bool image: modelData.kind === "image"
            readonly property bool multiLine: current && !image && modelData.text.length > 64
            readonly property string thumb: image ? root.thumbDir + "/" + modelData.line.split("\t")[0] + "." + modelData.ext : ""
            width: list.width
            height: image ? 70 : multiLine ? 54 : 38
            radius: 11
            color: current ? Theme.accentSoft : Theme.surfaceCard
            border.width: 1
            border.color: current ? Theme.accentBorder : Theme.hairline
            Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            MouseArea {
                id: rowMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.selected = row.index
                onClicked: root.copy(row.modelData)
            }

            Rectangle {
                id: glyphBadge
                anchors.left: parent.left
                anchors.leftMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24; radius: 7
                color: row.current ? Qt.alpha(Theme.accent, 0.22) : Theme.surfaceElevated

                Txt {
                    mono: true
                    anchors.centerIn: parent
                    text: row.modelData.kind === "link" ? "󰌹" : row.image ? "󰋩" : "󰅍"
                    color: Theme.accent
                    font.pixelSize: 13
                }
            }

            // an image's thumbnail: decoded the first time its row shows
            Process {
                id: decoder
                running: row.image
                command: ["sh", "-c", "mkdir -p \"${2%/*}\" && { [ -s \"$2\" ] || printf '%s\\n' \"$1\" | cliphist decode > \"$2\"; }",
                          "sh", row.modelData.line, row.thumb]
                onExited: thumbImage.source = "file://" + row.thumb
            }
            Rectangle {
                id: thumbWrap
                visible: row.image
                anchors.left: glyphBadge.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 88
                height: 52
                radius: 7
                color: Theme.surfaceElevated
                clip: true

                Image {
                    id: thumbImage
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 176
                }
            }

            Txt {
                anchors.left: row.image ? thumbWrap.right : glyphBadge.right
                anchors.leftMargin: 10
                anchors.right: delBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.text
                wrapMode: row.multiLine ? Text.WrapAnywhere : Text.NoWrap
                elide: Text.ElideRight
                maximumLineCount: row.multiLine ? 2 : 1
                color: row.current ? Theme.fg : Qt.alpha(Theme.fg, 0.85)
                font.pixelSize: 12
                font.weight: row.current ? Font.Medium : Font.Normal
            }

            // hover delete button
            Rectangle {
                id: delBtn
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24; radius: 12
                visible: row.current || rowMa.containsMouse || delMa.containsMouse
                color: delMa.containsMouse ? Qt.alpha(Theme.red, 0.22) : "transparent"

                Txt {
                    anchors.centerIn: parent
                    text: "✕"
                    color: delMa.containsMouse ? Theme.red : Theme.inkMuted
                    font.pixelSize: 10
                }
                MouseArea {
                    id: delMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.remove(row.modelData)
                }
            }
        }

        Txt {
            anchors.centerIn: parent
            visible: root.results.length === 0
            text: !root.loaded ? "Loading…"
                : root.entries.length === 0 ? "Nothing copied yet"
                : "Nothing matches \"" + root.query + "\""
            color: Theme.inkMuted
            font.pixelSize: 13
        }
    }

    // only when the list is taller than the card
    Rectangle {
        visible: list.contentHeight > list.height
        anchors.right: list.right
        anchors.rightMargin: -8
        y: list.y + list.visibleArea.yPosition * list.height
        width: 3
        height: list.visibleArea.heightRatio * list.height
        radius: 2
        color: Qt.alpha(Theme.fg, 0.28)
    }

    Item {
        id: footerBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 28

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Row {
                spacing: 4
                Keycap { text: "↵"; implicitHeight: 18 }
                Txt { anchors.verticalCenter: parent.verticalCenter; text: "copy"; color: Theme.inkMuted; font.pixelSize: 11 }
            }
            Row {
                spacing: 4
                Keycap { text: "Del"; implicitHeight: 18 }
                Txt { anchors.verticalCenter: parent.verticalCenter; text: "remove"; color: Theme.inkMuted; font.pixelSize: 11 }
            }
            Row {
                spacing: 4
                Keycap { text: "Esc"; implicitHeight: 18 }
                Txt { anchors.verticalCenter: parent.verticalCenter; text: "close"; color: Theme.inkMuted; font.pixelSize: 11 }
            }
        }

        Btn {
            visible: root.entries.length > 0
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 26
            active: root.wipeArmed
            activeColor: Theme.red
            glyph: "󰎟"
            text: root.wipeArmed ? "Click again to clear all" : "Clear all"
            fontSize: 11
            padding: 18
            onClicked: root.wipe()
        }
    }
}
