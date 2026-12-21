import QtQuick
import Quickshell
import Quickshell.Io

// The command menu: a header with notifications, settings, restart bar and
// power; batteries (when UPower reports any); quick-settings tiles
// (QuickTile; they stay open so the change shows, right click opens the
// fuller tool; an odd last one spans the row); a brightness slider on
// laptops; and system rows that close the menu. A running focus timer
// shows its countdown on this pill.
BarModule {
    id: root

    icon: "󰘳"
    iconColor: Pomodoro.done ? Theme.bg
             : Pomodoro.running ? Theme.accent : Qt.alpha(Theme.fg, 0.8)
    label: Pomodoro.running ? Pomodoro.fmt(Pomodoro.remaining) : Pomodoro.done ? "0:00" : ""
    labelMono: true
    // time's up: the pill stays red until acknowledged, so the signal
    // survives DND (which holds the dunst notification back)
    alert: Pomodoro.done
    accentPill: Pomodoro.running && !Pomodoro.done
    progress: Pomodoro.running ? Pomodoro.remaining / Pomodoro.total : -1

    onClicked: {
        Pomodoro.done = false
        menu.toggle()
    }

    // polled on every open, all read back from the system so a bar
    // restart can't desync the pills: keep-awake is a systemd-inhibit
    // holder process, night light is a running wlsunset
    property string profile: "balanced"
    property bool caffeine: false
    property bool nightLight: false
    property bool hasBacklight: false
    property int brightness: 50
    property bool btPresent: false
    property bool btOn: false
    property bool hasTimeshift: false
    property bool lockIdle: false  // scripts/idle locks before the screen goes off
    property bool lockRain: true  // lock screen style: matrix rain, else blur

    Process {
        id: stateProc
        // one printf, one guaranteed line per field — a missing tool
        // yields an empty line instead of shifting the indices below
        command: ["sh", "-c",
            "printf '%s\\n' " +
            "\"$(powerprofilesctl get 2>/dev/null)\" " +
            "\"$(brightnessctl -m -c backlight 2>/dev/null | head -n1)\" " +
            "\"$(pgrep -f '[w]hy=quickshell-caffeine' >/dev/null && echo awake)\" " +
            "\"$(pgrep -x wlsunset >/dev/null && echo night)\" " +
            "\"$(bluetoothctl show 2>/dev/null | awk '/Powered:/ { print $2; exit }')\" " +
            "\"$(command -v timeshift-launcher >/dev/null && echo timeshift)\" " +
            "\"$(cat '" + Theme.stateDir + "/lock-idle' 2>/dev/null)\" " +
            "\"$('" + Theme.shareDir + "/scripts/lock' style 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                if (root.profileOrder.indexOf(lines[0]) >= 0)
                    root.profile = lines[0]
                const bl = (lines[1] ?? "").split(",")
                root.hasBacklight = bl.length >= 4
                if (root.hasBacklight)
                    root.brightness = parseInt(bl[3]) || root.brightness
                root.caffeine = lines[2] === "awake"
                root.nightLight = lines[3] === "night"
                // "yes"/"no" from a controller; empty = no adapter
                root.btPresent = (lines[4] ?? "") !== ""
                root.btOn = lines[4] === "yes"
                root.hasTimeshift = lines[5] === "timeshift"
                root.lockIdle = lines[6] === "1"
                root.lockRain = lines[7] !== "blur"
            }
        }
    }

    readonly property var profileOrder: ["performance", "balanced", "power-saver"]
    readonly property var profileIcons: ({ performance: "󰓅", balanced: "󰾅", "power-saver": "󰾆" })
    readonly property var profileNames: ({ performance: "Performance", balanced: "Balanced", "power-saver": "Power saver" })

    function toggleBluetooth() {
        root.btOn = !root.btOn
        Quickshell.execDetached(["bluetoothctl", "power", root.btOn ? "on" : "off"])
    }

    function cycleProfile() {
        const next = profileOrder[(profileOrder.indexOf(profile) + 1) % profileOrder.length]
        Quickshell.execDetached(["powerprofilesctl", "set", next])
        profile = next
    }

    // history home while the Bell is hidden (it only shows during DND);
    // the `notifications` ipc name opens this copy, the bell has its own
    LazyPopout {
        id: notifHistory
        anchorItem: root
        ipcNames: ["notifications"]
        NotifyPopup {
            anchorItem: root
            ipcNames: ["notifications"]
        }
    }

    // Super+x (scripts/power) and the power button above
    LazyPopout {
        id: power
        anchorItem: root
        ipcNames: ["power"]
        PowerPopup { anchorItem: root }
    }

    LazyPopout {
        id: menu
        anchorItem: root
        ipcNames: ["commands"]

        Popout {
            id: menuPopout
            ipcNames: ["commands"]
            anchorItem: root
            alignRight: true
            cardWidth: 386
            cardHeight: col.implicitHeight + 2 * cardPadding

            onVisibleChanged: if (visible) {
                stateProc.running = true
                Batteries.refresh()
            }

            // compact circular icon action button for the top strip
            component IconBtn: Rectangle {
                id: ib
                property string glyph
                property color tint: Theme.fg
                property bool danger: false
                signal clicked()
                width: 32; height: 32; radius: 16
                color: danger ? (ibMa.containsMouse ? Theme.red : Qt.alpha(Theme.red, 0.16))
                     : ibMa.containsMouse ? Theme.surfaceHover : Theme.surfaceElevated
                border.width: 1
                border.color: danger ? Qt.alpha(Theme.red, 0.35)
                            : ibMa.containsMouse ? Theme.hairlineStrong : Theme.hairline
                scale: ibMa.pressed ? 0.92 : 1
                Behavior on color { ColorAnimation { duration: 130 } }
                Behavior on scale { NumberAnimation { duration: 80 } }

                Txt {
                    mono: true
                    anchors.centerIn: parent
                    text: ib.glyph
                    color: ib.danger ? (ibMa.containsMouse ? Theme.bg : Theme.red) : ib.tint
                    font.pixelSize: 15
                }
                MouseArea {
                    id: ibMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ib.clicked()
                }
            }

            Column {
                id: col
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 10

                // --- Top Control Center header + quick action icon bar ---
                Item {
                    width: parent.width
                    height: 36

                    Column {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Txt {
                            text: "Control Center"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                        Txt {
                            text: Quickshell.env("USER") + " · mango"
                            color: Theme.inkMuted
                            font.pixelSize: 10
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        IconBtn {
                            glyph: "󰂚"
                            onClicked: { menu.close(); notifHistory.open() }
                        }
                        IconBtn {
                            glyph: "󰒓"
                            onClicked: { menu.close(); BarIpc.call("settings", "open", "appearance") }
                        }
                        IconBtn {
                            glyph: "󰑓"
                            onClicked: { menu.close(); Quickshell.execDetached([Theme.shareDir + "/scripts/bar", "restart"]) }
                        }
                        IconBtn {
                            glyph: "󰐥"
                            danger: true
                            onClicked: { menu.close(); power.open() }
                        }
                    }
                }

                // --- Batteries card (when present) ---
                Rectangle {
                    visible: Batteries.devices.length > 0
                    width: parent.width
                    height: batCol.implicitHeight + 20
                    radius: Theme.radiusInner
                    color: Theme.surfaceCard
                    border.width: 1
                    border.color: Theme.hairline

                    Column {
                        id: batCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 10
                        spacing: 8

                        Repeater {
                            model: Batteries.devices

                            Column {
                                id: bat
                                required property var modelData
                                readonly property bool low: Batteries.isLow(modelData) && !modelData.charging
                                readonly property string more: Batteries.detail(modelData)
                                width: parent.width
                                spacing: 5

                                Item {
                                    width: parent.width
                                    height: 20

                                    Row {
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 8
                                        Txt {
                                            mono: true
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: Batteries.glyph(bat.modelData)
                                            color: bat.low ? Theme.red : Theme.accent
                                            font.pixelSize: 15
                                        }
                                        Txt {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: bat.modelData.name
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                        }
                                        Txt {
                                            visible: bat.more !== ""
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "· " + bat.more
                                            color: Theme.inkMuted
                                            font.pixelSize: 10
                                        }
                                    }
                                    Txt {
                                        mono: true
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: Batteries.charge(bat.modelData)
                                        color: bat.low ? Theme.red : Theme.fg
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Rectangle {
                                    visible: bat.modelData.pct >= 0
                                    width: parent.width
                                    height: 5
                                    radius: 2.5
                                    color: Qt.alpha(Theme.fg, 0.10)
                                    Rectangle {
                                        width: Math.max(0, Math.min(1, bat.modelData.pct / 100)) * parent.width
                                        height: parent.height
                                        radius: parent.radius
                                        color: bat.low ? Theme.red : Theme.accent
                                    }
                                }
                            }
                        }
                    }
                }

                // --- Quick settings 2-column grid (odd last tile spans full width) ---
                Flow {
                    id: tileFlow
                    width: parent.width
                    spacing: 8

                    readonly property var tiles: [
                            { icon: root.profileIcons[root.profile] ?? "󰾅",
                              name: "Power profile",
                              state: root.profileNames[root.profile] ?? root.profile,
                              active: root.profile !== "balanced",
                              run: () => root.cycleProfile() },
                            { icon: "󰅶", name: "Keep awake",
                              state: root.caffeine ? "On" : "Off",
                              active: root.caffeine,
                              run: () => {
                                  root.caffeine = !root.caffeine
                                  Quickshell.execDetached(["sh", "-c", root.caffeine
                                      ? "systemd-inhibit --what=idle --who=quickshell --why=quickshell-caffeine sleep infinity >/dev/null 2>&1 &"
                                      : "pkill -f '[w]hy=quickshell-caffeine'"])
                              } },
                            { icon: "󰌾", name: "Lock on idle",
                              state: root.lockIdle ? "On" : "Off",
                              active: root.lockIdle,
                              run: () => {
                                  root.lockIdle = !root.lockIdle
                                  Theme.writeState("lock-idle", root.lockIdle ? "1" : "0",
                                                   [Theme.shareDir + "/scripts/idle"])
                              } },
                            { icon: root.lockRain ? "󰊠" : "󰂵", name: "Lock style",
                              state: root.lockRain ? "Matrix" : "Blur",
                              active: root.lockRain,
                              run: () => {
                                  root.lockRain = !root.lockRain
                                  Quickshell.execDetached([Theme.shareDir + "/scripts/lock", "style",
                                                           root.lockRain ? "rain" : "blur"])
                              } },
                            { icon: Sys.micMuted ? "󰍭" : "󰍬", name: "Microphone",
                              state: Sys.micMuted ? "Muted" : "On",
                              alert: Sys.micMuted,
                              altFn: () => {
                                  menu.close()
                                  Quickshell.execDetached(["pavucontrol", "-t", "4"])
                              },
                              run: () => Sys.toggleMicMute() },
                            { icon: "󱩌", name: "Night light",
                              state: root.nightLight ? "On" : "Off",
                              active: root.nightLight,
                              run: () => {
                                  root.nightLight = !root.nightLight
                                  Quickshell.execDetached(["sh", "-c", root.nightLight
                                      ? "command -v wlsunset >/dev/null && (wlsunset -t 4500 -T 6500 >/dev/null 2>&1 &) || notify-send -a quickshell 'Night light' 'wlsunset is missing: add it to home/mango.nix in MisguidedNix'"
                                      : "pkill -x wlsunset"])
                              } },
                            { icon: Sys.dndOn ? "󰂛" : "󰂚", name: "Do not disturb",
                              state: Sys.dndOn ? "On" : "Off",
                              alert: Sys.dndOn,
                              altFn: () => {
                                  menu.close()
                                  notifHistory.open()
                              },
                              run: () => Sys.toggleDnd() },
                            root.btPresent ? {
                              icon: root.btOn ? "󰂯" : "󰂲", name: "Bluetooth",
                              state: root.btOn ? "On" : "Off",
                              active: root.btOn,
                              altFn: () => {
                                  menu.close()
                                  Quickshell.execDetached([Theme.shareDir + "/scripts/network"])
                              },
                              run: () => root.toggleBluetooth() } : null,
                            { icon: "󰔟", name: "Focus timer",
                              state: Pomodoro.running ? Pomodoro.fmt(Pomodoro.remaining) + " left"
                                                      : Pomodoro.minutes + " min",
                              active: Pomodoro.running,
                              adjust: Pomodoro.running ? null : dir => Pomodoro.nudge(dir),
                              run: () => Pomodoro.toggle() }
                        ].filter(t => t)

                    Repeater {
                        model: tileFlow.tiles
                        QuickTile {
                            required property int index
                            fullWidth: tileFlow.tiles.length % 2 === 1 && index === tileFlow.tiles.length - 1
                        }
                    }
                }

                // --- Display brightness card (laptops) ---
                Rectangle {
                    visible: root.hasBacklight
                    width: parent.width
                    height: 62
                    radius: Theme.radiusInner
                    color: Theme.surfaceCard
                    border.width: 1
                    border.color: Theme.hairline

                    TweakSlider {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 12
                        label: "󰃠  Display brightness"
                        wheel: true
                        from: 5; to: 100
                        value: root.brightness
                        suffix: "%"
                        applyFn: v => Quickshell.execDetached(
                            ["brightnessctl", "-c", "backlight", "set", v + "%"])
                        persistFn: v => {}  // hardware remembers; nothing to persist
                    }
                }

                // --- Compact 2-column system utility chips ---
                Rectangle {
                    width: parent.width
                    height: sysGrid.implicitHeight + 16
                    radius: Theme.radiusInner
                    color: Theme.surfaceCard
                    border.width: 1
                    border.color: Theme.hairline

                    Grid {
                        id: sysGrid
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 8
                        columns: 2
                        spacing: 6

                        Repeater {
                            model: [
                                { icon: "󰚰", label: "Update system",
                                  run: () => Quickshell.execDetached(["kitty", "-e",
                                      Theme.shareDir + "/scripts/nix-updates", "apply"]) },
                                // MisguidedNix itself: pull and rebuild
                                { icon: "󰊢", label: "Pull MisguidedNix",
                                  run: () => Quickshell.execDetached(["kitty", "-e",
                                      Theme.shareDir + "/scripts/setup-update"]) },
                                { icon: "󰍹", label: "Displays",
                                  run: () => BarIpc.call("settings", "open", "displays") },
                                { icon: "󰌌", label: "Keybindings",
                                  run: () => BarIpc.call("settings", "open", "keybinds") },
                                // Timeshift: roll back a bad update. timeshift-launcher
                                // asks for the password itself and lets root's window
                                // onto Xwayland (xhost).
                                root.hasTimeshift ? { icon: "󰁯", label: "Snapshots",
                                  run: () => Quickshell.execDetached(["timeshift-launcher"]) } : null
                            ].filter(r => r)

                            Rectangle {
                                id: utilRow
                                required property var modelData
                                width: (sysGrid.width - 6) / 2
                                height: 34
                                radius: 9
                                color: uMa.containsMouse ? Theme.surfaceHover : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 8
                                    Txt {
                                        mono: true
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: utilRow.modelData.icon
                                        color: Theme.accent
                                        font.pixelSize: 14
                                    }
                                    Txt {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: utilRow.modelData.label
                                        color: Qt.alpha(Theme.fg, 0.88)
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                    }
                                }
                                MouseArea {
                                    id: uMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        menu.close()
                                        utilRow.modelData.run()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
