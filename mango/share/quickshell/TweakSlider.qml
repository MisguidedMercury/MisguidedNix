import QtQuick

// Labeled slider for tweaks popups: applies live while dragging
// (throttled), persists on release. With wheel: true the mouse wheel nudges
// it and it persists once the wheel stops. WM-agnostic — callers supply
// applyFn/persistFn.
Item {
    id: ts

    property string label
    property real from: 0
    property real to: 40
    property real value: 0
    property bool isInt: true
    property string suffix: ""
    // what the number on the right says, when it isn't the value itself
    // (the bar size slider shows the height the bar comes out at)
    property var display: null
    // false: apply only on release (the menus and popups slider — the window
    // it lives in would otherwise resize under the cursor mid-drag)
    property bool live: true
    // the mouse wheel moves it: off by default, as a slider in a scrolling
    // pane (the settings tabs) would catch the wheel and change under a
    // page scroll; on for the quick ones (volume, brightness)
    property bool wheel: false
    property real wheelStep: 0

    required property var applyFn
    required property var persistFn

    signal committed(real v)

    property real drag: 0
    property real _wheelVal: 0
    readonly property real shown: ma.pressed ? drag : wheelPersist.running ? _wheelVal : value
    readonly property real frac: Math.min(Math.max((shown - from) / (to - from), 0), 1)
    readonly property bool active: ma.containsMouse || ma.pressed || wheelPersist.running

    function fmt(v) { return isInt ? Math.round(v) : Math.round(v * 100) / 100 }

    width: parent.width
    height: 44

    Txt {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.topMargin: 2
        text: ts.label
        color: Qt.alpha(Theme.fg, 0.88)
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    // tabular value pill on the right
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        height: 20
        width: valTxt.implicitWidth + 12
        radius: 6
        color: ts.active ? Theme.accentSoft : Theme.surfaceCard
        Behavior on color { ColorAnimation { duration: 140 } }

        Txt {
            id: valTxt
            mono: true
            anchors.centerIn: parent
            text: ts.display ? ts.display(ts.shown) : ts.fmt(ts.shown) + ts.suffix
            color: ts.active ? Theme.accent : Theme.inkSecondary
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    // thick pill track + filled progress + tactile thumb
    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        height: 8
        radius: 4
        color: Qt.alpha(Theme.fg, 0.11)

        Rectangle {
            width: Math.max(height, ts.frac * parent.width)
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }

        // subtle halo while hovering/dragging
        Rectangle {
            readonly property real cx: Math.max(8, Math.min(parent.width - 8, ts.frac * parent.width))
            x: cx - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: ts.active ? 24 : 0
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.accent, 0.22)
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            readonly property real cx: Math.max(8, Math.min(parent.width - 8, ts.frac * parent.width))
            x: cx - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: ma.pressed ? 18 : ts.active ? 17 : 15
            height: width
            radius: width / 2
            color: Theme.fg
            border.width: 2
            border.color: Theme.bg
            Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutQuad } }
        }
    }

    // throttle live applies while dragging
    Timer {
        id: applyThrottle
        interval: 60
        onTriggered: ts.applyFn(ts.fmt(ts.drag))
    }

    Timer {
        id: wheelPersist
        interval: 250
        onTriggered: {
            const v = ts.fmt(ts._wheelVal)
            if (!ts.live) ts.applyFn(v)
            ts.persistFn(v)
            ts.committed(v)
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.topMargin: 16
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function at(mx) {
            const f = Math.min(Math.max(mx / width, 0), 1)
            return ts.from + f * (ts.to - ts.from)
        }
        onPressed: m => { wheelPersist.stop(); ts.drag = at(m.x); if (ts.live) applyThrottle.restart() }
        onPositionChanged: m => {
            if (pressed) { ts.drag = at(m.x); if (ts.live) applyThrottle.restart() }
        }
        onReleased: {
            const v = ts.fmt(ts.drag)
            ts.applyFn(v)
            ts.persistFn(v)
            ts.committed(v)
        }
        onWheel: w => {
            if (!ts.wheel) {
                w.accepted = false
                return
            }
            const dir = w.angleDelta.y > 0 ? 1 : w.angleDelta.y < 0 ? -1 : 0
            if (dir === 0) return
            const step = ts.wheelStep > 0 ? ts.wheelStep
                       : (ts.isInt ? (ts.to - ts.from >= 50 ? 2 : 1) : 0.05)
            const base = wheelPersist.running ? ts._wheelVal : ts.value
            ts._wheelVal = Math.min(Math.max(base + dir * step, ts.from), ts.to)
            const v = ts.fmt(ts._wheelVal)
            if (ts.live) ts.applyFn(v)
            wheelPersist.restart()
        }
    }
}
