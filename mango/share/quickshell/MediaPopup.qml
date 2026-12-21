import QtQuick
import Quickshell.Services.Mpris

// Now-playing popup (right-click the Media module): art, the player's
// name, track info, click-to-seek, transport buttons, and a player picker
// when more than one MPRIS player is up. State comes from the Media module
// (`media`) so the two never disagree.
Popout {
    id: root

    required property var media
    readonly property var player: media.player

    // players don't announce position while paused, so read it on open
    onVisibleChanged: if (visible) media.pos = player?.position ?? 0

    cardWidth: 344
    cardHeight: col.implicitHeight + 2 * cardPadding

    // soft for previous / next, accent for play / pause (active)
    component TransportButton: Btn {
        anchors.verticalCenter: parent.verticalCenter
        width: active ? 48 : 38
        height: active ? 40 : 34
        radius: active ? 20 : 17
        fontSize: active ? 20 : 16
        bold: false
        ink: active ? Theme.bg : Theme.fg
    }

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 14

        Row {
            width: parent.width
            spacing: 14

            Rectangle {
                id: artFrame
                width: 88
                height: 88
                radius: Theme.radiusInner
                color: Theme.surfaceElevated
                border.width: 1
                border.color: Theme.hairline
                clip: true

                Image {
                    id: art
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    // decode at twice the frame, not the art's full size
                    sourceSize: Qt.size(176 * root.s, 176 * root.s)
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
                Txt {
                    mono: true
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: "󰝚"
                    color: Theme.inkMuted
                    font.pixelSize: 30
                }
            }

            Column {
                width: parent.width - artFrame.width - parent.spacing
                anchors.verticalCenter: artFrame.verticalCenter
                spacing: 4

                Rectangle {
                    visible: (root.player?.identity ?? "") !== ""
                    height: 18
                    width: idTxt.implicitWidth + 12
                    radius: 9
                    color: Theme.accentSoft
                    Txt {
                        id: idTxt
                        anchors.centerIn: parent
                        text: root.player?.identity ?? ""
                        color: Theme.accent
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }
                Txt {
                    width: parent.width
                    text: root.player?.trackTitle ?? ""
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                }
                Txt {
                    width: parent.width
                    text: root.media.artistText
                    color: Theme.inkSecondary
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
                Txt {
                    width: parent.width
                    visible: (root.player?.trackAlbum ?? "") !== ""
                    text: root.player?.trackAlbum ?? ""
                    color: Theme.inkMuted
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
        }

        // click-to-seek; hidden for streams that report no length
        Item {
            width: parent.width
            height: 34
            visible: root.media.timed

            Txt {
                mono: true
                anchors.left: parent.left
                anchors.top: parent.top
                text: root.media.fmt(root.media.pos)
                color: Theme.inkMuted
                font.pixelSize: 10
            }
            Txt {
                mono: true
                anchors.right: parent.right
                anchors.top: parent.top
                text: root.media.fmt(root.media.len)
                color: Theme.inkMuted
                font.pixelSize: 10
            }

            Rectangle {
                id: seekTrack
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                height: 6
                radius: 3
                color: Qt.alpha(Theme.fg, 0.12)

                readonly property real frac: Math.min(Math.max(root.media.pos / root.media.len, 0), 1)
                Rectangle {
                    width: Math.max(height, seekTrack.frac * parent.width)
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent
                }
                // the popup sliders' knob
                Rectangle {
                    x: Math.max(7, Math.min(parent.width - 7, seekTrack.frac * parent.width)) - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: seekMa.containsMouse ? 16 : 13
                    height: width
                    radius: width / 2
                    color: Theme.fg
                    border.width: 2
                    border.color: Theme.bg
                    Behavior on width { NumberAnimation { duration: 100 } }
                }
            }
            MouseArea {
                id: seekMa
                anchors.fill: parent
                anchors.topMargin: 12
                hoverEnabled: true
                enabled: root.player?.canSeek ?? false
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: m => {
                    const frac = Math.min(Math.max(m.x / width, 0), 1)
                    root.player.position = frac * root.media.len
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12

            TransportButton {
                text: "󰒮"
                allowed: root.player?.canGoPrevious ?? false
                onClicked: root.player.previous()
            }
            TransportButton {
                active: true
                text: root.media.playing ? "󰏤" : "󰐊"
                allowed: root.player?.canTogglePlaying ?? false
                onClicked: root.player.togglePlaying()
            }
            TransportButton {
                text: "󰒭"
                allowed: root.player?.canGoNext ?? false
                onClicked: root.player.next()
            }
        }

        Rectangle {
            visible: Mpris.players.values.length > 1
            width: parent.width
            height: playerCol.implicitHeight + 12
            radius: Theme.radiusInner
            color: Theme.surfaceCard
            border.width: 1
            border.color: Theme.hairline

            Column {
                id: playerCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 6
                spacing: 2

                // other players, only when there's a choice to make
                Repeater {
                    model: Mpris.players.values.length > 1 ? Mpris.players.values : []

                    ListRow {
                        required property var modelData
                        height: 32
                        active: modelData === root.player
                        check: true
                        glyph: modelData.playbackState === MprisPlaybackState.Playing ? "󰐊" : "󰏤"
                        text: modelData.identity
                        onClicked: root.media.manual = modelData
                    }
                }
            }
        }
    }
}
