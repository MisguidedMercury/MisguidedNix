import QtQuick

// Do-not-disturb indicator: a red bell-off icon, shown only while DND is
// on. Click resumes notifications, right click opens the history; the
// Commands tile toggles it too.
BarModule {
    id: root

    visible: Sys.dndOn
    icon: "󰂛"
    iconColor: Theme.red

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            history.toggle()
        else
            Sys.toggleDnd()
    }

    // its own copy, under the bell on this bar's output: the `notifications`
    // ipc name belongs to the command menu's copy, which answers on the
    // focused output and could open it on another screen
    LazyPopout {
        id: history
        anchorItem: root
        NotifyPopup { anchorItem: root }
    }
}
