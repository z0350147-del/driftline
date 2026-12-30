import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// час у різних містах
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
    Component.onCompleted: h.more.askZones()
    readonly property var places: h.more.places.map((p, i) => {
        const off = h.more.offsets[i]
        if (off === undefined) return { name: p[0], ready: false, h: 0, m: 0, sub: "" }
        const t = new Date(s.now.getTime() + off * 60000), home = -s.now.getTimezoneOffset(), diff = (off - home) / 60
        return { name: p[0], ready: true, h: t.getUTCHours(), m: t.getUTCMinutes(), sub: diff === 0 ? L.t("як у тебе") : (diff > 0 ? "+" : "−") + Math.abs(diff) + L.t(" год") }
    })
    function txt(p) { return p.ready ? String(p.h).padStart(2, "0") + ":" + String(p.m).padStart(2, "0") : "--:--" }
    Column {
        visible: v.look === "list"; x: 22; y: 16; spacing: 4
        Repeater { model: v.places; Item {
            id: r
            required property var modelData
            required property int index
            width: 256; height: 44; transform: Appear { side: true; from: 30; delay: r.index * 60 }
            T { y: 4; width: 150; text: r.modelData.name; font { pixelSize: 15; bold: true } }
            T { y: 24; text: r.modelData.sub; opacity: 0.55; font.pixelSize: 11 }
            T { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: v.txt(r.modelData); color: v.accent; font { pixelSize: 25; bold: true } }
        } }
    }
    Row {
        visible: v.look === "row"; anchors.centerIn: parent; spacing: 22
        Repeater { model: v.places; Column {
            id: f
            required property var modelData
            readonly property bool night: modelData.h < 7 || modelData.h >= 21
            width: 88; spacing: 8
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter; width: 62; height: 62; radius: 31; color: f.night ? Theme.fade(0.1) : v.accent
                readonly property color ink: f.night ? Theme.text : Theme.bg
                Rectangle { x: 29.5; y: 14; width: 3; height: 18; radius: 1.5; color: parent.ink; transformOrigin: Item.Bottom; rotation: (f.modelData.h % 12 + f.modelData.m / 60) * 30 }
                Rectangle { x: 30; y: 7; width: 2; height: 25; radius: 1; color: parent.ink; transformOrigin: Item.Bottom; rotation: f.modelData.m * 6 }
                Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: parent.ink }
            }
            T { width: 88; horizontalAlignment: Text.AlignHCenter; text: f.modelData.name; font { pixelSize: 12; bold: true } }
            T { width: 88; horizontalAlignment: Text.AlignHCenter; text: v.txt(f.modelData); opacity: 0.65; font.pixelSize: 11 }
        } }
    }
}
