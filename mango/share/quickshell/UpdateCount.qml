pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Pending updates, counted once for every output's bar: how many of the
// flake's inputs (nixpkgs, home-manager...) have moved upstream since
// flake.lock (scripts/nix-updates count), hourly and on `qs ipc call
// updates check` (the update terminal calls it when it's done).
Singleton {
    id: root

    property int count: 0
    function check() { proc.running = true }

    Process {
        id: proc
        command: [Theme.shareDir + "/scripts/nix-updates", "count"]
        stdout: StdioCollector {
            onStreamFinished: root.count = parseInt(text.trim()) || 0
        }
    }
    Timer {
        interval: 3600 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }
    Connections {
        target: BarIpc
        function onCall(target, fn, arg) {
            if (target === "updates" && fn === "check") root.check()
        }
    }
}
