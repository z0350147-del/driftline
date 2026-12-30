import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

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
    readonly property string since: L.t("Увімкнено о ") + Qt.formatTime(new Date(s.now.getTime() - h.upMin * 60000), "HH:mm")
    Item { visible: v.look === "bar"; anchors.fill: parent
        T { x: 22; y: 16; text: L.t("Час роботи"); opacity: 0.65 }
        T { x: 22; y: 34; text: v.h.uptime; font { pixelSize: 32; bold: true } }
        WgBar { x: 22; y: 86; width: 236; tint: v.accent; value: v.h.upMin / 1440; live: v.live }
        T { x: 22; y: 110; text: v.since; opacity: 0.65; font.pixelSize: 12 } T { anchors.right: parent.right; anchors.rightMargin: 22; y: 110; text: L.t("24 год"); opacity: 0.45; font.pixelSize: 12 } }
    WgRing { visible: v.look === "ring"; anchors.fill: parent; inset: 14; thick: 12; tint: v.accent; value: v.h.upMin % 1440 / 1440
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: -9; text: Math.floor(v.h.upMin / 60) + ":" + String(v.h.upMin % 60).padStart(2, "0"); font { pixelSize: 32; bold: true } }
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: 20; text: L.t("працює"); opacity: 0.65 } }
    Row { visible: v.look === "text"; anchors.centerIn: parent; spacing: 14
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: v.accent
            Rectangle { id: beat; anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: "transparent"; border { width: 2; color: v.accent }
                ParallelAnimation { running: v.live && v.visible && v.look === "text"; paused: running && Load.heavy; loops: Animation.Infinite; NumberAnimation { target: beat; property: "scale"; from: 1; to: 2.8; duration: 1600 } NumberAnimation { target: beat; property: "opacity"; from: 0.8; to: 0; duration: 1600 } } } }
        Column { T { text: v.h.uptime; font { pixelSize: 21; bold: true } } T { text: v.since; opacity: 0.65; font.pixelSize: 12 } } }
}
