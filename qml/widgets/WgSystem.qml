import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// уся система в одному віджеті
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
    readonly property var rows: [["cpu", L.t("Процесор")], ["gpu", L.t("Відеокарта")], ["ram", L.t("Пам’ять")], ["disk", L.t("Диск")]]
    Item {
        visible: v.look === "rings"; anchors.fill: parent
        Repeater { model: v.rows; WgRing { required property var modelData; required property int index; anchors.fill: parent; calm: 0.015; inset: 12 + index * 17; thick: 12; tint: Qt.alpha(v.accent, 1 - index * 0.2); value: v.h.value(modelData[0]); live: v.live } }
        T { anchors.centerIn: parent; text: v.s.cpuTemp + "°"; font { pixelSize: 20; bold: true } }
    }
    Column {
        visible: v.look === "bars"; x: 22; y: 18; spacing: 9
        Repeater { model: v.rows; Item {
            id: b
            required property var modelData
            width: 276; height: 34
            T { text: b.modelData[1]; font.bold: true }
            T { anchors.right: parent.right; text: v.h.label(b.modelData[0]); color: v.accent; font.bold: true }
            WgBar { calm: 0.015; y: 22; width: 276; height: 8; tint: v.accent; value: v.h.value(b.modelData[0]); live: v.live }
        } }
    }
    Column {
        visible: v.look === "text"; x: 22; y: 16; spacing: 5
        T { text: (Quickshell.env("USER") ?? "") + "@driftline"; color: v.accent; font { family: "monospace"; pixelSize: 15; bold: true } }
        T { text: "─".repeat(24); opacity: 0.3; font.family: "monospace" }
        Repeater { model: [["cpu", v.h.label("cpu") + "  " + v.s.deg(v.s.cpuTemp)], ["gpu", v.h.label("gpu") + "  " + v.s.deg(v.s.gpuTemp)], ["ram", v.s.ramText], ["disk", v.s.diskText], ["net", v.s.net], ["up", v.h.uptime]]
            Row { required property var modelData; T { width: 70; text: parent.modelData[0]; color: v.accent; font { family: "monospace"; pixelSize: 13 } } T { text: parent.modelData[1]; font { family: "monospace"; pixelSize: 13 } } } }
    }
}
