import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Volume popup (click the Volume module): the output and its mute pill,
// volume and output picker, a card's profiles when it has more than one
// (HDMI needs an HDMI profile; only the one in use shows until clicked),
// the microphone with a live meter, each
// playing app's volume with its own mute, and pavucontrol. Read live from
// PipeWire. Never taller than the screen: past that, it scrolls.
Popout {
    id: root
    ipcNames: ["volume"]

    cardWidth: 364
    // the card sits edgeInset below the bar; as much again is left below it
    cardHeight: Math.min(col.implicitHeight + 2 * cardPadding,
                         (height - 2 * Theme.edgeInset) / s)

    // filter only on what a node has before it's bound (type, name), or
    // binding would change the list and rebind it forever
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream)
    // microphones only: cameras are non-stream nodes too
    readonly property var sources: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioSource)
    // what apps are playing (output streams; the meter below is an input
    // stream, so it never shows), grouped by app: Firefox's four tabs are
    // one Firefox slider that moves them all
    readonly property var outStreams: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream)
    readonly property var apps: {
        const groups = []
        for (const n of outStreams) {
            const name = appLabel(n)
            const g = groups.find(g => g.name === name)
            if (g) g.nodes.push(n)
            else groups.push({ name: name, nodes: [n] })
        }
        return groups
    }

    // bound so their volume and mute stay live; only while open, the
    // bar's own Volume pill tracks the default output itself
    PwObjectTracker { objects: root.visible ? root.sinks.concat(root.sources, root.outStreams) : [] }

    // the cards' profiles, read when the popup opens and after a change
    property var profiles: []  // {card, desc, profile, label, active}
    readonly property var cards: {
        const out = []
        for (const p of profiles) {
            let c = out.find(x => x.card === p.card)
            if (!c) { c = { card: p.card, desc: p.desc, rows: [] }; out.push(c) }
            c.rows.push(p)
        }
        return out.filter(c => c.rows.length > 1)
    }
    Process {
        id: profilesRead
        command: [Theme.shareDir + "/scripts/audio-profiles"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const l of text.split("\n")) {
                    const f = l.split("\t")
                    if (f.length >= 5) out.push({ card: f[0], desc: f[1], profile: f[2], label: f[3], active: f[4] === "1" })
                }
                root.profiles = out
            }
        }
    }
    Process {
        id: profileSet
        onExited: profilesRead.running = true
    }
    function setProfile(card, profile) {
        profileSet.command = [Theme.shareDir + "/scripts/audio-profiles", "set", card, profile]
        profileSet.running = true
    }
    onVisibleChanged: if (visible) profilesRead.running = true

    readonly property var current: Pipewire.defaultAudioSink
    readonly property var audio: current?.audio ?? null
    // the default source only if it is a microphone: with none chosen,
    // PipeWire can hand back an output, and "mute input" would mute it
    readonly property var mic: Pipewire.defaultAudioSource?.type === PwNodeType.AudioSource
                               ? Pipewire.defaultAudioSource : null
    readonly property var micAudio: mic?.audio ?? null

    // the microphone's live level, only while the popup is open
    PwNodePeakMonitor {
        id: meter
        node: root.mic
        enabled: root.visible && root.mic !== null
    }

    function label(n) { return n.description || n.nickname || n.name }
    function appLabel(n) { return n.properties?.["application.name"] || n.name || "app" }
    function pct(a) { return a ? Math.round(a.volume * 100) : 0 }

    // red while muted
    component MutePill: Btn {
        glyph: active ? "󰖁" : "󰕾"
        text: active ? "Muted" : "Mute"
        activeColor: Theme.red
        ink: active ? Theme.bg : Theme.fg
        glyphInk: active ? Theme.bg : Theme.accent
        padding: 22
    }

    // the default device highlighted
    component DeviceRow: ListRow {
        required property var modelData
        property var chosen: null
        active: modelData === chosen
        check: true
        height: 32
        text: root.label(modelData)
    }

    component Card: Rectangle {
        default property alias body: innerCol.data
        width: parent.width
        height: innerCol.implicitHeight + 20
        radius: Theme.radiusInner
        color: Theme.surfaceCard
        border.width: 1
        border.color: Theme.hairline

        Column {
            id: innerCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 10
            spacing: 6
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: col
            width: parent.width
            spacing: 10

            // --- Header ---
            PopupHeader {
                glyph: root.audio?.muted ? "󰝟"
                     : root.pct(root.audio) < 25 ? "󰕿"
                     : root.pct(root.audio) < 65 ? "󰖀" : "󰕾"
                glyphColor: root.audio?.muted ? Theme.inkMuted : Theme.accent
                title: "Audio"
                subtitle: (root.current ? root.label(root.current) : "No output")
                        + " · " + (root.audio?.muted ? "Muted" : root.pct(root.audio) + "%")

                MutePill {
                    active: root.audio?.muted ?? false
                    onClicked: if (root.audio) root.audio.muted = !root.audio.muted
                }
            }

            // --- Output card ---
            Card {
                SectionLabel { topPadding: 0; text: "Output" }

                TweakSlider {
                    wheel: true
                    label: "Master volume"
                    from: 0; to: 100
                    value: root.pct(root.audio)
                    suffix: "%"
                    applyFn: v => {
                        if (!root.audio) return
                        root.audio.muted = false
                        root.audio.volume = v / 100
                    }
                    persistFn: v => {}   // PipeWire remembers
                }

                Repeater {
                    model: root.sinks
                    DeviceRow {
                        chosen: root.current
                        glyph: "󰓃"
                        onClicked: Pipewire.preferredDefaultAudioSink = modelData
                    }
                }

                Txt {
                    visible: root.sinks.length === 0
                    text: "No outputs available"
                    color: Theme.inkMuted
                    font.pixelSize: 12
                    leftPadding: 8
                }
            }

            // --- Profile: per card with a choice; the outputs above follow.
            // Only the one in use shows; clicking it, or the heading, lists the
            // rest, and picking one folds the list again ---
            Repeater {
                model: root.cards
                Card {
                    id: cardBox
                    required property var modelData
                    property bool open: false
                    readonly property bool hasActive: modelData.rows.some(r => r.active)
                    Connections {
                        target: root
                        function onVisibleChanged() { cardBox.open = false }
                    }

                    Item {
                        width: parent.width
                        height: 20

                        SectionLabel {
                            anchors.left: parent.left
                            anchors.right: more.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            topPadding: 0
                            bottomPadding: 0
                            elide: Text.ElideRight
                            text: root.cards.length > 1 ? "Profile · " + cardBox.modelData.desc : "Audio Profile"
                        }
                        Txt {
                            id: more
                            visible: cardBox.hasActive
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            text: cardBox.open ? "Less  󰅃" : (cardBox.modelData.rows.length - 1) + " more  󰅀"
                            color: moreMa.containsMouse ? Theme.fg : Theme.inkSecondary
                        }
                        MouseArea {
                            id: moreMa
                            anchors.fill: parent
                            enabled: cardBox.hasActive
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: cardBox.open = !cardBox.open
                        }
                    }
                    Repeater {
                        model: cardBox.modelData.rows
                        ListRow {
                            required property var modelData
                            visible: cardBox.open || modelData.active || !cardBox.hasActive
                            height: 30
                            glyphSize: 13
                            glyph: "󰋋"
                            check: true
                            active: modelData.active
                            text: modelData.label
                            onClicked: {
                                if (modelData.active) { cardBox.open = !cardBox.open; return }
                                cardBox.open = false
                                root.setProfile(modelData.card, modelData.profile)
                            }
                        }
                    }
                }
            }

            // --- Input: only with a microphone ---
            Card {
                visible: root.sources.length > 0

                Item {
                    width: parent.width
                    height: 28

                    SectionLabel {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        topPadding: 0
                        text: "Microphone"
                    }
                    MutePill {
                        visible: root.micAudio !== null
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 24
                        active: root.micAudio?.muted ?? false
                        onClicked: if (root.micAudio) root.micAudio.muted = !root.micAudio.muted
                    }
                }

                TweakSlider {
                    wheel: true
                    visible: root.micAudio !== null
                    label: "Input level"
                    from: 0; to: 100
                    value: root.pct(root.micAudio)
                    suffix: "%"
                    applyFn: v => {
                        if (!root.micAudio) return
                        root.micAudio.volume = v / 100
                    }
                    persistFn: v => {}
                }

                // live level: square root so speech fills a useful part of the
                // bar; red near clipping
                Rectangle {
                    visible: root.micAudio !== null
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Qt.alpha(Theme.fg, 0.10)

                    Rectangle {
                        readonly property real level: root.micAudio?.muted ? 0 : Math.min(1, Math.sqrt(meter.peak))
                        width: parent.width * level
                        height: parent.height
                        radius: 3
                        color: level > 0.92 ? Theme.red : Theme.accent
                        Behavior on width { NumberAnimation { duration: 75 } }
                    }
                }

                Repeater {
                    model: root.sources
                    DeviceRow {
                        chosen: root.mic
                        glyph: "󰍬"
                        onClicked: Pipewire.preferredDefaultAudioSource = modelData
                    }
                }
            }

            // --- Apps: each thing playing, its own level and mute ---
            Card {
                visible: root.apps.length > 0
                SectionLabel { topPadding: 0; text: "Applications" }

                Repeater {
                    model: root.apps

                    Item {
                        id: appItem
                        required property var modelData
                        readonly property bool muted: modelData.nodes[0]?.audio?.muted ?? false
                        width: parent.width
                        height: 44

                        Rectangle {
                            id: appMute
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 14
                            color: appItem.muted ? Theme.red
                                 : amMa.containsMouse ? Theme.surfaceHover : Theme.surfaceElevated
                            border.width: 1
                            border.color: appItem.muted ? "transparent" : Theme.hairline
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Txt {
                                mono: true
                                anchors.centerIn: parent
                                text: appItem.muted ? "󰖁" : "󰕾"
                                color: appItem.muted ? Theme.bg : Theme.accent
                                font.pixelSize: 13
                            }
                            MouseArea {
                                id: amMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const next = !appItem.muted
                                    for (const n of appItem.modelData.nodes)
                                        if (n.audio) n.audio.muted = next
                                }
                            }
                        }

                        TweakSlider {
                            wheel: true
                            anchors.left: appMute.right
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            label: appItem.modelData.name
                            from: 0; to: 100
                            value: root.pct(appItem.modelData.nodes[0].audio)
                            suffix: "%"
                            applyFn: v => {
                                for (const n of appItem.modelData.nodes)
                                    if (n.audio) { n.audio.muted = false; n.audio.volume = v / 100 }
                            }
                            persistFn: v => {}
                        }
                    }
                }
            }

            // --- Footer mixer button ---
            Btn {
                width: parent.width
                height: 34
                glyph: "󰕾"
                text: "Open full mixer (pavucontrol)"
                fontSize: 12
                onClicked: {
                    root.visible = false
                    Quickshell.execDetached(["pavucontrol"])
                }
            }
        }
    }
}
