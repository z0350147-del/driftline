import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.qml.core

// рядок поверх гри: навантаження й температури. Клацати крізь нього можна
PanelWindow {
    id: w
    property var s
    readonly property var parts: [["CPU", s.cpu, s.cpuTemp]].concat(s.gpuOn ? [["GPU", s.gpu, s.gpuTemp]] : [], [["RAM", s.ram, 0]])
    screen: Screens.all.find(o => o.name === Wm.focusedMonitor?.name) ?? Screens.seat
    anchors { top: true; left: true }
    margins { top: 12; left: 12 }
    implicitWidth: row.width + 28; implicitHeight: 32
    color: "transparent"; exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "driftline-game"
    mask: Region {}
    Rectangle {
        anchors.fill: parent; radius: 16; color: "#b3000000"
        Row {
            id: row
            anchors.centerIn: parent; spacing: 16
            Repeater {
                model: 3
                Row {
                    id: one
                    required property int index
                    readonly property var it: w.parts[index]
                    visible: !!it; spacing: 6
                    T { text: one.it?.[0] ?? ""; color: "#99ffffff"; font { pixelSize: 12; bold: true } }
                    T { text: Math.round((one.it?.[1] ?? 0) * 100) + "%" + (one.it?.[2] > 0 ? "  " + Math.round(one.it[2]) + "°" : ""); color: one.it?.[2] >= 88 ? "#ff8a7a" : "#ffffff"; font { pixelSize: 12; bold: true } }
                }
            }
        }
    }
}
