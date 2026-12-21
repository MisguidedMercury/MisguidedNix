import QtQuick
import Quickshell

// Settings: a floating window, the tabs down the left and the tab's content
// on the right; mango moves and resizes it like any other window. A tab is
// built the first time it's shown. Apply at the foot of the strip shows
// once the Keybinds or Rules tab has saved something mango isn't running
// yet; a dot marks which.
// IPC: `settings toggle | close | open <tab>`; a tab's own name (keybinds,
// rules, layouts / tweaks, wallpapers, displays) toggles or opens that
// tab, and `wallpapers random | set <path>` go to the Wallpaper pane.
FloatingWindow {
    id: root
    title: "Settings"
    color: Theme.bg
    visible: false

    // content lays out at 1080p sizes and scales whole, like the popups
    readonly property real s: Theme.popupScale
    minimumSize: Qt.size(820 * s, 520 * s)

    readonly property var ipcNames: ["settings", "keybinds", "rules", "layouts", "tweaks", "wallpapers", "displays"]
    Connections {
        target: BarIpc
        function onCall(target, fn, arg) {
            if (root.ipcNames.indexOf(target) >= 0)
                root.ipc(fn, arg, target)
        }
    }

    // focused: toggling closes it; open on another tag or output: toggling
    // brings it to where you are
    readonly property bool focused: Wm.of(Wm.monitor).appid === "org.quickshell"
                                    && Wm.of(Wm.monitor).title === title
    // the first open sizes it to the focused output; later opens keep the
    // size it was given, shrunk to fit a smaller output without forgetting it
    property size wanted: Qt.size(0, 0)
    property size applied: Qt.size(0, 0)
    function show() {
        if (visible && focused)
            return
        if (visible) {
            // open elsewhere: unmapped first, mapped here a tick later (the
            // same tick is a no-op), sized while unmapped
            visible = false
            Qt.callLater(show)
            return
        }
        const scr = Quickshell.screens.find(o => o.name === Wm.monitor) ?? Quickshell.screens[0]
        const sw = scr ? scr.width : 1920
        const sh = scr ? scr.height : 1080
        if (wanted.width === 0)
            wanted = Qt.size(Math.round(Math.min(1560, sw / s - 64) * s), Math.round(sh * 0.8))
        else if (width !== applied.width || height !== applied.height)
            wanted = Qt.size(width, height)  // resized since the last open
        applied = Qt.size(Math.min(wanted.width, sw - 64 * s), Math.min(wanted.height, Math.round(sh * 0.9)))
        implicitWidth = applied.width
        implicitHeight = applied.height
        BarIpc.closePopups(null)
        visible = true
    }
    // mango's close (Super+q) ends the window without telling `visible`
    onClosed: visible = false

    function ipc(fn, arg, target) {
        if (target === "wallpapers" && fn === "random") { ensureTab("wallpaper"); wallpaperLoader.item?.applyRandom(); return }
        if (target === "wallpapers" && fn === "set") { ensureTab("wallpaper"); wallpaperLoader.item?.apply(arg); return }
        const own = { keybinds: "keybinds", rules: "rules", layouts: "layout", tweaks: "layout", wallpapers: "wallpaper", displays: "displays" }
        if (fn === "close") {
            visible = false
        } else if (fn === "toggle") {
            const i = target in own ? tabs.findIndex(t => t.key === own[target]) : tab
            if (visible && focused && tab === i) { visible = false; return }
            tab = i
            show()
        } else if (fn === "open") {
            const i = tabs.findIndex(t => t.key === (target in own ? own[target] : arg))
            tab = i < 0 ? 0 : i
            show()
        }
    }
    function takeFocus() { inner.forceActiveFocus() }

    property int tab: 0
    // Appearance first: sizes are what people look for first, and they
    // aren't the bar's alone (the menus and popups size sizes every popup)
    readonly property var tabs: [
        { key: "appearance", label: "Appearance", icon: "󰏘" },
        { key: "keybinds",   label: "Keybinds",   icon: "󰌌" },
        { key: "rules",      label: "Rules",      icon: "󰖲" },
        { key: "layout",     label: "Layout",     icon: "󰕰" },
        { key: "bar",        label: "Bar",        icon: "󰍜" },
        { key: "wallpaper",  label: "Wallpaper",  icon: "󰸉" },
        { key: "displays",   label: "Displays",   icon: "󰍹" }
    ]
    readonly property bool keybindsDirty: keybindsLoader.item?.dirty ?? false
    readonly property bool rulesDirty: rulesLoader.item?.dirty ?? false
    readonly property bool dirty: keybindsDirty || rulesDirty
    // the open tab's key: the panes show by key, so the order can change
    readonly property string current: tabs[tab]?.key ?? ""
    readonly property int stripWidth: 204

    property var _loadedTabs: ({})
    function ensureTab(key) {
        if (!_loadedTabs[key])
            _loadedTabs = Object.assign({}, _loadedTabs, { [key]: true })
    }
    // the panes that hear shown() and hidden(), by tab key; null until
    // their tab is first opened
    function paneOf(key) {
        switch (key) {
        case "keybinds":  return keybindsLoader.item
        case "rules":     return rulesLoader.item
        case "wallpaper": return wallpaperLoader.item
        case "displays":  return displaysLoader.item
        default:          return null
        }
    }
    function sync(hide) {
        if (hide)
            for (const k of ["keybinds", "rules", "wallpaper", "displays"])
                paneOf(k)?.hidden()
        if (visible) {
            const cur = tabs[tab].key
            ensureTab(cur)
            paneOf(cur)?.shown()
        }
    }
    onVisibleChanged: {
        if (visible)
            takeFocus()
        sync(!visible)
    }
    // Ctrl+PageDown / Ctrl+PageUp walk the tabs (Ctrl+Tab is the
    // Keybinds tab's chips). Window shortcuts: they fire before the
    // search field or the wallpaper grid can swallow the key.
    Shortcut { sequences: ["Ctrl+PgDown"]; onActivated: root.tab = (root.tab + 1) % root.tabs.length }
    Shortcut { sequences: ["Ctrl+PgUp"]; onActivated: root.tab = (root.tab + root.tabs.length - 1) % root.tabs.length }
    onTabChanged: {
        takeFocus()
        if (visible)
            sync(true)
    }
    // Apply: scripts/keybinds apply reloads mango's config
    function apply() { rulesLoader.item?.apply(); keybindsLoader.item?.apply() }

    Item {
        width: parent.width / root.s
        height: parent.height / root.s
        scale: root.s
        transformOrigin: Item.TopLeft

        Item {
            id: inner
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.visible = false

            // --- Left frosted sidebar ---
            Rectangle {
                id: sidebar
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: root.stripWidth
                color: Qt.alpha(Theme.fg, 0.03)

                // right hairline divider
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 1
                    color: Theme.hairline
                }

                // Sidebar title
                Row {
                    id: sideHeader
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 18
                    spacing: 10

                    Rectangle {
                        width: 34; height: 34; radius: 10
                        color: Theme.accentSoft
                        border.width: 1
                        border.color: Theme.accentBorder
                        Txt {
                            mono: true
                            anchors.centerIn: parent
                            text: ""
                            color: Theme.accent
                            font.pixelSize: 16
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Txt {
                            text: "Settings"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                        Txt {
                            text: "mango desktop"
                            color: Theme.inkMuted
                            font.pixelSize: 10
                        }
                    }
                }

                Column {
                    id: strip
                    anchors.top: sideHeader.bottom
                    anchors.topMargin: 16
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 4

                    Repeater {
                        model: root.tabs

                        Item {
                            id: tabWrap
                            required property var modelData
                            required property int index
                            readonly property bool tabDirty: (modelData.key === "keybinds" && root.keybindsDirty)
                                                          || (modelData.key === "rules" && root.rulesDirty)
                            width: strip.width
                            height: 38

                            ListRow {
                                anchors.fill: parent
                                glyph: tabWrap.modelData.icon
                                text: tabWrap.modelData.label
                                active: root.tab === tabWrap.index
                                height: 38
                                leftMargin: 12
                                glyphWidth: 18
                                glyphSize: 15
                                fontSize: 13
                                activeColor: Theme.accentSoft
                                glyphInk: active ? Theme.accent : Theme.inkSecondary
                                ink: active ? Theme.fg : Qt.alpha(Theme.fg, 0.82)
                                onClicked: root.tab = tabWrap.index
                            }

                            // unsaved changes indicator dot
                            Rectangle {
                                visible: tabWrap.tabDirty
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 7; height: 7; radius: 3.5
                                color: Theme.accent
                            }
                        }
                    }
                }

                // saved changes mango isn't running yet: one click reloads it
                Btn {
                    visible: root.dirty
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: closeBtn.top
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.bottomMargin: 8
                    height: 38
                    glyph: "󰑓"
                    text: "Apply changes"
                    active: true
                    fontSize: 12
                    onClicked: root.apply()
                }

                // no click-outside here: this, Esc, or mango's close
                Btn {
                    id: closeBtn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 12
                    height: 32
                    glyph: "󰅖"
                    text: "Close · Esc"
                    fontSize: 11
                    restColor: Theme.surfaceCard
                    ink: Theme.inkSecondary
                    glyphInk: Theme.inkMuted
                    onClicked: root.visible = false
                }
            }

            // --- Right content canvas ---
            Item {
                id: content
                anchors.left: sidebar.right
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 22

                Loader {
                    active: !!root._loadedTabs["appearance"]
                    visible: root.current === "appearance"
                    anchors.fill: parent
                    sourceComponent: Component {
                        Flickable {
                            contentHeight: appearanceTweaks.implicitHeight
                            clip: true
                            AppearanceTweaks { id: appearanceTweaks; width: Math.min(540, parent.width) }
                        }
                    }
                }

                Loader {
                    id: keybindsLoader
                    active: !!root._loadedTabs["keybinds"]
                    visible: root.current === "keybinds"
                    anchors.fill: parent
                    sourceComponent: Component { KeybindsPane { popup: root } }
                }

                Loader {
                    id: rulesLoader
                    active: !!root._loadedTabs["rules"]
                    visible: root.current === "rules"
                    anchors.fill: parent
                    sourceComponent: Component { RulesPane { popup: root } }
                }

                Loader {
                    active: !!root._loadedTabs["layout"]
                    visible: root.current === "layout"
                    anchors.fill: parent
                    sourceComponent: Component {
                        Flickable {
                            contentHeight: layoutTweaks.implicitHeight
                            clip: true
                            LayoutTweaks { id: layoutTweaks; width: Math.min(540, parent.width) }
                        }
                    }
                }

                Loader {
                    active: !!root._loadedTabs["bar"]
                    visible: root.current === "bar"
                    anchors.fill: parent
                    sourceComponent: Component {
                        Flickable {
                            contentHeight: barTweaks.implicitHeight
                            clip: true
                            BarTweaks { id: barTweaks; width: Math.min(540, parent.width) }
                        }
                    }
                }

                Loader {
                    id: wallpaperLoader
                    active: !!root._loadedTabs["wallpaper"]
                    visible: root.current === "wallpaper"
                    anchors.fill: parent
                    sourceComponent: Component { WallpaperPane { popup: root } }
                }

                Loader {
                    id: displaysLoader
                    active: !!root._loadedTabs["displays"]
                    visible: root.current === "displays"
                    anchors.fill: parent
                    sourceComponent: Component { DisplaysPane {} }
                }
            }
        }
    }
}
