import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// острів на решті моніторів: столи цього монітора, час, погода. Клац, і сюди приходить справжній острів із меню
PanelWindow {
    id: w
    property var cfg
    property var s
    signal called(int tab)
    readonly property bool away: Screens.seat?.name === screen?.name     // тут зараз стоїть справжній
    property bool shown: !away && !s.booting
    // справжній з'являється за мить: зникаємо не раніше, щоб місце не блимнуло порожнім
    property real k: shown ? 1 : 0
    Behavior on k { SequentialAnimation { PauseAnimation { duration: w.away ? 140 : 0 } NumberAnimation { duration: w.away ? 60 : 180 } } }
    anchors { top: true; left: true; right: true }
    implicitHeight: 60; exclusiveZone: Screens.over; color: "transparent"
    mask: Region { item: w.shown ? island : null }

    readonly property var space: Wm.monitors.values.find(o => o.name === w.screen?.name)?.activeWorkspace ?? null
    property int current: 1
    readonly property int at: space?.id ?? 0
    onAtChanged: if (at > 0) current = at
    Component.onCompleted: if (at > 0) current = at
    readonly property int count: Wm.count(cfg.workspaces, current, screen?.name)
    function go(n) { if (n >= 1 && n <= count) Screens.go(n, w.screen) }

    Rectangle {
        id: island
        readonly property real place: w.cfg.islandPos === "left" ? 0 : w.cfg.islandPos === "right" ? 1 : 0.5
        x: 12 + (parent.width - width - 24) * place; y: 6
        width: row.implicitWidth + 32; height: 40; radius: 20; color: w.s.skin
        Behavior on color { ColorAnimation { duration: 300 * Load.k } }
        opacity: w.k; visible: opacity > 0
        scale: area.pressed ? 0.96 : hover.hovered ? 1.04 : 1
        Behavior on scale { NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } }
        HoverHandler { id: hover }
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => w.s.setVolume(w.s.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05)) }
        MouseArea { id: area; anchors.fill: parent; onClicked: w.called(0) }
        Row {
            id: row
            anchors.centerIn: parent; height: 36; spacing: 14
            Row {
                visible: w.cfg.islandSpaces !== false && Wm.spaces; anchors.verticalCenter: parent.verticalCenter; height: 24
                property real turned: 0
                WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => { parent.turned += e.angleDelta.y; if (Math.abs(parent.turned) < 120) return; w.go(w.current + (parent.turned > 0 ? -1 : 1)); parent.turned = 0 } }
                Repeater {
                    model: w.count
                    Item {
                        id: cell
                        required property int index
                        readonly property bool active: w.current === index + 1 && (!Wm.loose || w.at > 0)
                        readonly property bool busy: Wm.spacesOn(w.screen?.name).some(o => o.id === cell.index + 1 && (Wm.hypr || o.toplevels.values.length > 0))
                        width: dot.width + 6; height: 24
                        Rectangle {
                            id: dot
                            anchors.centerIn: parent; width: cell.active ? 18 : 7; height: 7; radius: 3.5
                            color: cell.active ? w.cfg.color1 : Theme.fade(m.containsMouse ? 0.9 : cell.busy ? 0.65 : 0.22)
                            scale: cell.active || cell.busy || m.containsMouse ? 1 : 0.72
                            Behavior on width { NumberAnimation { duration: 300 * Load.k; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 250 * Load.k } }
                        }
                        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: w.go(cell.index + 1) }
                    }
                }
            }
            T { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(w.s.now, "HH:mm"); font { pixelSize: 17; bold: true } }
            T { visible: w.cfg.islandDate === true; anchors.verticalCenter: parent.verticalCenter; text: L.loc.toString(w.s.now, "ddd, d MMM"); font.pixelSize: 13; opacity: 0.65 }
            Row {
                visible: w.cfg.islandWeather !== false; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                SkyIcon { anchors.verticalCenter: parent.verticalCenter; sky: w.s.sky; night: w.s.now.getHours() >= 20 || w.s.now.getHours() < 6; tint: w.cfg.color1; running: island.visible && !(w.space?.toplevels.values.length > 0) }
                T { anchors.verticalCenter: parent.verticalCenter; text: w.s.temp; font { pixelSize: 14; bold: true } }
            }
        }
    }
}
