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
    readonly property var dn: h.history("down")
    readonly property var up: h.history("up")
    readonly property real peak: Math.max(0.1, ...dn, ...up)
    function spd(x) { return x < 1 ? Math.round(x * 1000) + L.t(" КБ/с") : x.toFixed(1) + L.t(" МБ/с") }
    Item {
        visible: v.look !== "arrows"; anchors.fill: parent
        T { x: 20; y: 14; text: "↓ " + v.spd(v.s.down); font { pixelSize: 17; bold: true } }
        T { anchors.right: parent.right; anchors.rightMargin: 20; y: 17; text: "↑ " + v.spd(v.s.up); opacity: 0.65 }
    }
    // 40 видимих стовпчиків і ще один, що заїжджає справа
    WgScroll { visible: v.look === "bars"; x: 20; y: 50; width: 278; height: 72; step: 7; revision: v.h.revision; period: v.h.period; live: v.live
        Row { height: 72; spacing: 2
            Repeater { model: v.look === "bars" ? 41 : 0; Rectangle { required property int index; readonly property real a: v.dn[v.dn.length - 41 + index] ?? 0; width: 5; radius: 2.5; anchors.bottom: parent.bottom; height: 4 + 68 * a / v.peak; color: a > 0 ? v.accent : Theme.fade(0.14) } } } }
    ClippingRectangle { visible: v.look === "line"; anchors.fill: parent; color: "transparent"; radius: Math.max(20, Math.min(32, v.cfg.cardRadius))
        WgLine { y: 50; width: 340; height: 100; values: v.look === "line" ? v.dn : []; scrolling: true; revision: v.h.revision; period: v.h.period; top0: v.peak * 1.1; tint: v.accent; live: v.live }
        WgLine { y: 50; width: 340; height: 100; values: v.look === "line" ? v.up : []; scrolling: true; revision: v.h.revision; period: v.h.period; top0: v.peak * 1.1; tint: Theme.text; fill: false; opacity: 0.6; live: v.live } }
    Row { visible: v.look === "arrows"; anchors.centerIn: parent; spacing: 26
        Repeater { model: [["down", v.s.down, L.t("Завантаження")], ["up", v.s.up, L.t("Віддача")]]
            Column { id: nc; required property var modelData; width: 98; spacing: 3
                readonly property bool busy: modelData[1] > 0.05
                Item { width: 98; height: 28; clip: true
                    T { id: ar; anchors.horizontalCenter: parent.horizontalCenter; text: nc.modelData[0] === "down" ? "↓" : "↑"; color: v.accent; font { pixelSize: 22; bold: true }
                        readonly property int dir: nc.modelData[0] === "down" ? 1 : -1
                        SequentialAnimation on y { running: nc.busy && v.live && v.visible && !Load.heavy; loops: Animation.Infinite; onStopped: ar.y = 0
                            NumberAnimation { from: -28 * ar.dir; to: 0; duration: 350; easing.type: Easing.OutCubic } PauseAnimation { duration: 200 } NumberAnimation { to: 28 * ar.dir; duration: 300; easing.type: Easing.InCubic } } } }
                T { width: 98; horizontalAlignment: Text.AlignHCenter; text: v.spd(nc.modelData[1]); font { pixelSize: 16; bold: true } }
                T { width: 98; horizontalAlignment: Text.AlignHCenter; text: nc.modelData[2]; opacity: 0.6; font.pixelSize: 11 } } } }
}
