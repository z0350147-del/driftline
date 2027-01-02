import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.qml.core

// рядок поверх гри: навантаження й температури. Клацати крізь нього можна
PanelWindow {
    id: w
    property var s
    property var cfg
    readonly property real k: cfg.gameSize / 12
    readonly property var parts: (cfg.gameShow === "gpu" && s.gpuOn ? [] : [["CPU", s.cpu, s.cpuTemp]]).concat(s.gpuOn ? [["GPU", s.gpu, s.gpuTemp]] : [], cfg.gameShow === "all" ? [["RAM", s.ram, 0]] : [])
    readonly property bool low: cfg.gameSpot[0] === "b"
    readonly property bool east: cfg.gameSpot[1] === "r"
    screen: Screens.all.find(o => o.name === Wm.focusedMonitor?.name) ?? Screens.seat
    anchors { top: !low; bottom: low; left: !east; right: east }
    margins { top: 12; bottom: 12; left: 12; right: 12 }
    implicitWidth: row.width + 28 * k; implicitHeight: 32 * k
    color: "transparent"; exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "driftline-game"
    mask: Region {}
    Rectangle {
        anchors.fill: parent; radius: height / 2; color: Qt.rgba(0, 0, 0, 1 - w.cfg.gameFade)
        Row {
            id: row
            anchors.centerIn: parent; spacing: 16 * w.k
            Repeater {
                model: 3
                Row {
                    id: one
                    required property int index
                    readonly property var it: w.parts[index]
                    visible: !!it; spacing: 6 * w.k
                    HudText { cfg: w.cfg; text: one.it?.[0] ?? ""; opacity: 0.65 }
                    HudText { cfg: w.cfg; text: Math.round((one.it?.[1] ?? 0) * 100) + "%" + (one.it?.[2] > 0 ? "  " + Math.round(one.it[2]) + "°" : ""); color: one.it?.[2] >= 88 ? "#ff8a7a" : "#ffffff" }
                }
            }
            HudText { cfg: w.cfg; visible: w.cfg.gameClock; text: Qt.formatTime(w.s.now, "HH:mm") }
        }
    }
}
