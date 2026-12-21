import QtQuick
import Quickshell

// LazyLoader for a Popout: the PanelWindow (and its trackers, timers, lists)
// isn't created until first click or matching BarIpc call.
LazyLoader {
    id: root

    property Item anchorItem: null
    property var ipcNames: []
    active: false

    function load() {
        if (!active) active = true
        return item
    }
    function toggle() { const p = load(); if (p) p.visible = !p.visible }
    function open()   { const p = load(); if (p) p.visible = true }
    function close()  { if (item) item.visible = false }

    readonly property var _scr: (anchorItem && anchorItem.QsWindow.window)
                                ? anchorItem.QsWindow.window.screen : null
    readonly property bool _onFocused: !_scr || Wm.monitor === "" || _scr.name === Wm.monitor

    property Connections _ipc: Connections {
        target: BarIpc
        // once loaded, Popout's own Connections handles IPC
        enabled: root.ipcNames.length > 0 && !root.active
        function onCall(target, fn, arg) {
            if (root.ipcNames.indexOf(target) < 0 || !root._onFocused)
                return
            if (fn === "close")
                return
            const p = root.load()
            if (p) p.ipc(fn, arg, target)
        }
    }
}
