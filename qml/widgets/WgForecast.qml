import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// крива температури й дощ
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
    readonly property var x_: h.wx
    readonly property var temps: x_ ? x_.hourly.temperature_2m.slice(0, 8) : []
    readonly property real low: Math.min(...temps) - 1
    readonly property real high: Math.max(...temps) + 1
    T { anchors.centerIn: parent; visible: !v.x_; text: L.t("Погоди поки немає"); opacity: 0.5 }
    Item {
        visible: v.look === "curve" && !!v.x_; anchors.fill: parent
        T { x: 22; y: 14; text: L.t("Найближчі години"); font.bold: true } T { anchors.right: parent.right; anchors.rightMargin: 22; y: 10; text: v.s.temp.replace("C", ""); color: v.accent; font { pixelSize: 22; bold: true } }
        WgLine { x: 28; y: 66; width: 344; height: 62; tint: v.accent; values: v.temps.map(t => (t - v.low) / Math.max(1, v.high - v.low)); live: v.live }
        Repeater { model: v.temps.length; Item { id: p; required property int index; x: 28 + 344 * index / 7
            T { x: -20; width: 40; y: 46; horizontalAlignment: Text.AlignHCenter; text: Math.round(v.temps[p.index]) + "°"; font { pixelSize: 11; bold: true } }
            T { x: -20; width: 40; y: 140; horizontalAlignment: Text.AlignHCenter; text: v.x_.hourly.time[p.index].slice(11, 13); font.pixelSize: 11; opacity: 0.5 } } }
    }
    Item {
        visible: v.look === "rain" && !!v.x_; anchors.fill: parent
        T { x: 22; y: 14; text: L.t("Імовірність дощу"); font.bold: true }
        Row { x: 22; y: 42; spacing: 10; Repeater { model: v.x_ ? 6 : 0; Item {
            id: r
            required property int index
            readonly property int chance: v.x_.daily.precipitation_probability_max[index] ?? 0
            width: 41; height: 94
            Rectangle { width: 41; height: 74; radius: 12; color: Theme.fade(0.07) }
            Rectangle { y: 74 - height; width: 41; height: Math.max(8, 74 * r.chance / 100); radius: Math.min(12, height / 2); color: Qt.alpha(v.accent, 0.35 + 0.65 * r.chance / 100); Behavior on height { NumberAnimation { duration: 700 * Load.k; easing.type: Load.back } } }
            T { width: 41; y: 28; horizontalAlignment: Text.AlignHCenter; text: r.chance + "%"; color: r.chance > 52 ? Theme.bg : Theme.text; font { pixelSize: 11; bold: true } }
            T { width: 41; y: 79; horizontalAlignment: Text.AlignHCenter; text: v.uk.toString(new Date(v.x_.daily.time[r.index] + "T12:00"), "ddd"); opacity: 0.55; font.pixelSize: 11 }
        } } }
    }
}
