import QtQuick
import qs.qml.core

// годинник і міста
Ios {
    id: v
    tint: Theme.light ? ["#000000", "#000000"] : null
    property real t: 0              // секунди від півночі
    function sync() { const n = new Date(); t = n.getHours() * 3600 + n.getMinutes() * 60 + n.getSeconds() }
    Component.onCompleted: sync()
    onLookChanged: if (look === "cities") h.more.askZones()
    Timer { interval: 1000; repeat: true; running: v.live && v.visible && v.look === "small"; onTriggered: v.sync() }
    IosDial { visible: v.look === "small"; anchors.fill: parent; anchors.margins: 13; kit: v; hour: Math.floor(v.t / 3600); minute: Math.floor(v.t / 60) % 60; second: v.t % 60 }
    readonly property var places: look !== "cities" ? [] : h.more.places.map((p, i) => {
        const off = h.more.offsets[i], home = -s.now.getTimezoneOffset()
        if (off === undefined) return { name: p[0], ready: false, h: 0, m: 0, day: "", sub: "" }
        const t = new Date(s.now.getTime() + off * 60000), mine = new Date(s.now.getTime() + home * 60000), days = Math.round((Date.UTC(t.getUTCFullYear(), t.getUTCMonth(), t.getUTCDate()) - Date.UTC(mine.getUTCFullYear(), mine.getUTCMonth(), mine.getUTCDate())) / 86400000), diff = (off - home) / 60
        return { name: p[0], ready: true, h: t.getUTCHours(), m: t.getUTCMinutes(), day: days > 0 ? L.t("Завтра") : days < 0 ? L.t("Вчора") : L.t("Сьогодні"), sub: diff === 0 ? L.t("як у тебе") : (diff > 0 ? "+" : "−") + Math.abs(diff) + L.t(" год") }
    })
    Row { visible: v.look === "cities"; anchors.centerIn: parent; spacing: 10
        Repeater { model: v.places; Column {
            id: c
            required property var modelData
            width: 74; spacing: 1
            IosDial { anchors.horizontalCenter: parent.horizontalCenter; width: 70; height: 70; kit: v; opacity: c.modelData.ready ? 1 : 0.4; hour: c.modelData.h; minute: c.modelData.m; night: c.modelData.h < 6 || c.modelData.h >= 18 }
            Item { width: 1; height: 5 }
            T { width: 74; horizontalAlignment: Text.AlignHCenter; color: v.ink; text: c.modelData.name; font { pixelSize: 12; weight: 600 } }
            T { width: 74; horizontalAlignment: Text.AlignHCenter; color: v.soft(0.55); text: c.modelData.day; font.pixelSize: 11 }
            T { width: 74; horizontalAlignment: Text.AlignHCenter; color: v.soft(0.55); text: c.modelData.sub; font.pixelSize: 11 }
        } } }
}
