import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// робочі столи
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    // кожен монітор показує свій стіл
    readonly property var here: QsWindow.window?.screen ?? null
    readonly property int at: (Screens.all.length > 1 && here ? Screens.spaceOf(here)?.id : Wm.focusedWorkspace?.id) ?? 0
    property int now: 1
    onAtChanged: if (at > 0 || Wm.loose) now = at
    Component.onCompleted: if (at > 0 || Wm.loose) now = at
    readonly property int count: Math.max(3, Math.min(10, Wm.count(cfg.workspaces, now, here?.name)))
    function busy(n) { return Wm.spacesOn(here?.name).some(w => w.id === n && w.toplevels.values.length > 0) }
    function go(n) { Screens.go(n, here) }
    Row {
        visible: v.look === "dots"; anchors.centerIn: parent; spacing: 10
        Repeater { model: v.count; Rectangle {
            required property int index
            readonly property bool on: v.now === index + 1
            width: on ? 42 : 16; height: 16; radius: 8; color: on ? v.accent : Theme.fade(v.busy(index + 1) ? 0.5 : 0.16)
            Behavior on width { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } } Behavior on color { ColorAnimation { duration: 200 * Load.k } }
            MouseArea { anchors.fill: parent; anchors.margins: -5; onClicked: v.go(parent.index + 1) }
        } }
    }
    Grid {
        visible: v.look === "grid"; anchors.centerIn: parent; spacing: 8; columns: Math.ceil(v.count / 2)
        Repeater { model: v.count; Rectangle {
            id: g
            required property int index
            readonly property bool on: v.now === index + 1
            width: (212 - 8 * (Math.ceil(v.count / 2) - 1)) / Math.ceil(v.count / 2); height: 62; radius: 14; color: on ? v.accent : Theme.fade(gm.containsMouse ? 0.2 : 0.08)
            Behavior on color { ColorAnimation { duration: 200 * Load.k } }
            T { anchors.centerIn: parent; text: g.index + 1; color: g.on ? Theme.bg : Theme.text; font { pixelSize: 20; bold: true } }
            Rectangle { visible: v.busy(g.index + 1); anchors.horizontalCenter: parent.horizontalCenter; y: 48; width: 5; height: 5; radius: 2.5; color: g.on ? Theme.bg : v.accent }
            MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: v.go(g.index + 1) }
        } }
    }
    Item {
        visible: v.look === "big"; anchors.fill: parent
        WgRoll { anchors.horizontalCenter: parent.horizontalCenter; y: 6; text: String(v.now); size: 88; color: v.accent }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 118; text: L.t("Робочий стіл"); opacity: 0.65; font.pixelSize: 15 }
        MouseArea { anchors.fill: parent; onClicked: v.go(v.now % v.count + 1); onWheel: e => v.go(e.angleDelta.y > 0 ? Math.max(1, v.now - 1) : Math.min(v.count, v.now + 1)) }
    }
}
