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
    readonly property string key: d.type
    readonly property real val: h.value(key)
    readonly property string txt: h.label(key)
    readonly property string name: WidgetKit.type(key)?.name ?? ""
    readonly property color tint: val > 0.9 || (key === "temp" && val > 0.75) ? "#ff6b6b" : accent
    WgChip { visible: v.look === "chip"; title: v.name; sub: v.h.detail(v.key)
        WgRing { anchors.fill: parent; thick: 5; tint: v.tint; value: v.val; calm: 0.015; live: v.live }
        T { anchors.centerIn: parent; text: v.txt; font { pixelSize: 13; bold: true } } }
    Loader { active: v.look === "ring"; anchors.fill: parent; sourceComponent: Gauge { tint: v.tint; value: v.val; text: v.txt; label: v.name; live: v.live } }
    ClippingRectangle {
        visible: v.look === "wave"; anchors.fill: parent; radius: width / 2; color: "transparent"
        Waves { id: tide; anchors.fill: parent; level: v.look === "wave" ? Math.max(0, Math.min(1, v.val)) : 0; tint: v.tint; running: v.live && visible && level > 0; Behavior on level { NumberAnimation { duration: 700 * Load.k; easing.type: Easing.OutCubic } } }
        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 3; color: Qt.alpha(v.tint, 0.5) } }
        WgWords { text: v.txt; name: v.name; width: 170; height: 170; ink: Theme.text }
        // та сама назва темним, але лише під водою
        Item { y: 170 - height; width: 170; height: Math.max(0, tide.level * 170 - 7); clip: true; WgWords { text: v.txt; name: v.name; y: parent.height - 170; width: 170; height: 170; ink: Theme.bg } }
    }
    ClippingRectangle {
        visible: v.look === "graph"; anchors.fill: parent; color: "transparent"; radius: Math.max(20, Math.min(32, v.cfg.cardRadius))
        WgLine { x: 0; y: 56; width: 270; height: 74; tint: v.tint; values: v.look === "graph" ? v.h.history(v.key) : []; scrolling: true; revision: v.h.revision; period: v.h.period; live: v.live }
        T { x: 20; y: 14; text: v.name; font.bold: true } T { x: 20; y: 33; text: v.h.detail(v.key); opacity: 0.6; font.pixelSize: 12 }
        T { anchors.right: parent.right; anchors.rightMargin: 20; y: 12; text: v.txt; color: v.tint; font { pixelSize: 26; bold: true } }
    }
    Item {
        visible: v.look === "bar"; anchors.fill: parent
        T { x: 20; y: 14; text: v.name; font.bold: true } T { x: 20; y: 32; text: v.h.detail(v.key); opacity: 0.6; font.pixelSize: 12 }
        T { anchors.right: parent.right; anchors.rightMargin: 20; y: 14; text: v.txt; font { pixelSize: 24; bold: true } }
        WgBar { calm: 0.015; x: 20; y: 60; width: 230; tint: v.tint; value: v.val; live: v.live }
    }
}
