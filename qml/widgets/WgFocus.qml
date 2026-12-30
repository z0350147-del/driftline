import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// помодоро: 25 хвилин роботи, 5 перерви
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
    readonly property var f: h.more
    readonly property string txt: s.clockText(f.focusLeft)
    readonly property string state_: f.focusRest ? L.t("Перерва") : f.focusOn ? L.t("Працюємо") : L.t("Таймер для роботи")
    Item {
        visible: v.look === "ring"; anchors.fill: parent
        WgRing { anchors.fill: parent; inset: 12; tint: v.accent; value: v.f.focusLeft / v.f.focusFull }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 48; text: v.state_; opacity: 0.65; font.pixelSize: 12 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 62; text: v.txt; font { pixelSize: 38; bold: true } }
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 118; spacing: 8
            WgKey { icon: v.f.focusOn ? "pause" : "play"; on: true; tint: v.accent; onClicked: v.f.focusToggle() }
            WgKey { icon: "restart"; tint: v.accent; onClicked: v.f.focusReset() } }
    }
    Item {
        visible: v.look === "card"; anchors.fill: parent
        T { x: 22; y: 14; text: v.state_; opacity: 0.65 }
        T { x: 22; y: 30; text: v.txt; color: v.accent; font { pixelSize: 42; bold: true } }
        WgBar { x: 22; y: 92; width: 276; height: 8; tint: v.accent; value: v.f.focusLeft / v.f.focusFull; live: v.live && v.f.focusOn }
        Row { anchors.right: parent.right; anchors.rightMargin: 20; y: 28; spacing: 8
            WgKey { icon: v.f.focusOn ? "pause" : "play"; on: true; tint: v.accent; onClicked: v.f.focusToggle() }
            WgKey { icon: "restart"; tint: v.accent; onClicked: v.f.focusReset() } }
    }
}
