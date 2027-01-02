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
    readonly property var lead: h.apps.slice(0, 4)
    Item { visible: v.look === "list"; anchors.fill: parent
        T { x: 22; y: 16; text: L.t("Час за комп’ютером"); opacity: 0.65 }
        T { x: 22; y: 34; text: v.h.span(v.h.total); color: v.accent; font { pixelSize: 34; bold: true } }
        Column { x: 22; y: 94; spacing: 10; Repeater { model: v.lead
            Item { id: wl; required property var modelData; width: 316; height: 32
                T { width: 220; text: v.h.appName(wl.modelData[0]); maximumLineCount: 1 } T { anchors.right: parent.right; text: v.h.span(wl.modelData[1]); opacity: 0.65; font.pixelSize: 12 }
                WgBar { y: 22; width: 316; height: 6; tint: v.accent; value: wl.modelData[1] / Math.max(1, v.h.total); live: v.live } } } } }
    Item { id: donut; visible: v.look === "ring"; anchors.fill: parent
        Repeater { model: v.look === "ring" ? v.lead : []
            WgRing { required property var modelData; required property int index; anchors.fill: parent; inset: 12 + index * 14; thick: 10; tint: Qt.alpha(v.accent, 1 - index * 0.2); value: modelData[1] / Math.max(1, v.h.total) } }
        Column { anchors.centerIn: parent
            T { anchors.horizontalCenter: parent.horizontalCenter; text: Math.floor(v.h.total / 3600) + ":" + String(Math.floor(v.h.total / 60) % 60).padStart(2, "0"); font { pixelSize: 24; bold: true } }
            T { width: 80; horizontalAlignment: Text.AlignHCenter; text: v.lead.length ? v.h.appName(v.lead[0][0]) : L.t("сьогодні"); opacity: 0.6; font.pixelSize: 11 } } }
    Item { visible: v.look === "columns"; anchors.fill: parent
        T { x: 22; y: 14; text: L.t("За екраном"); opacity: 0.65 } T { anchors.right: parent.right; anchors.rightMargin: 22; y: 12; text: v.h.span(v.h.total); color: v.accent; font { pixelSize: 16; bold: true } }
        Row { x: 22; y: 44; spacing: 12; Repeater { model: v.lead
            Item { id: wc; required property var modelData; required property int index; width: 65; height: 140
                Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 22; width: 65; height: Math.max(10, 100 * wc.modelData[1] / Math.max(1, v.lead[0][1])); radius: 12; color: Qt.alpha(v.accent, 1 - wc.index * 0.18); Behavior on height { NumberAnimation { duration: 700 * Load.k; easing.type: Load.back } } transform: Appear { delay: wc.index * 80 } }
                T { anchors.bottom: parent.bottom; width: 65; horizontalAlignment: Text.AlignHCenter; text: v.h.appName(wc.modelData[0]); font.pixelSize: 11; maximumLineCount: 1 } } } } }
}
