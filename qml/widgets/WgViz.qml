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
    readonly property var lv: s.levels
    readonly property bool idle: lv.length === 0
    property real t: 0
    // коли тихо, смужки дихають хвилею
    NumberAnimation on t { from: 0; to: 2 * Math.PI; duration: 4000; loops: Animation.Infinite; running: v.live && v.visible && v.idle && v.look !== "wave"; paused: running && Load.heavy }
    function at(i, n) { return idle ? 0.1 + 0.08 * Math.sin(t + i * 0.45) : Math.min(1, (lv[Math.floor(i * lv.length / n)] ?? 0) / 100) }
    WgSwell { visible: v.look === "wave"; anchors.fill: parent; levels: v.lv; tint: v.accent; live: v.live && v.look === "wave"; soft: (v.d?.k ?? 1) * 1200 < Screen.width - 60 }
    Row {
        visible: v.look === "bars"; anchors.centerIn: parent; height: 100; spacing: 4
        Repeater { model: v.look === "bars" ? 36 : 0; Rectangle { required property int index; width: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter; height: 7 + 93 * v.at(index, 36); color: Qt.alpha(v.accent, 0.55 + 0.45 * v.at(index, 36))
            Behavior on height { enabled: !v.idle; NumberAnimation { duration: 80 } } } }
    }
    Row {
        visible: v.look === "dots"; anchors.centerIn: parent; spacing: 6
        Repeater { model: v.look === "dots" ? 26 : 0
            Column { id: vc; required property int index; readonly property real a: v.at(index, 26); spacing: 5
                Repeater { model: 7; Rectangle { required property int index; width: 9; height: 9; radius: 4.5; color: (6 - index) / 7 < vc.a ? v.accent : Theme.fade(0.09); Behavior on color { ColorAnimation { duration: 120 } } } } } }
    }
    Item {
        visible: v.look === "ring"; anchors.fill: parent
        Repeater { model: v.look === "ring" ? 48 : 0
            Item { id: vr; required property int index; anchors.centerIn: parent; rotation: index * 7.5
                readonly property real a: v.at(index < 24 ? index : 47 - index, 24)
                Rectangle { antialiasing: true; x: -2.5; y: -58 - height; width: 5; height: 5 + 40 * vr.a; radius: 2.5; color: v.accent; opacity: 0.5 + 0.5 * vr.a; Behavior on height { enabled: !v.idle; NumberAnimation { duration: 80 } } } } }
        Icon { anchors.centerIn: parent; width: 44; height: 44; name: "note"; tint: v.accent; scale: 1 + 0.25 * v.at(1, 24); Behavior on scale { NumberAnimation { duration: 100 } } }
    }
}
