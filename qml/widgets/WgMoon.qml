import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// фаза Місяця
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
    // вік Місяця рахуємо від відомого нового місяця, без інтернету
    function phase(t) { const x = (t / 86400000 - 10962.7597) / 29.530588853; return x - Math.floor(x) }
    readonly property real now: phase(s.now.getTime())
    readonly property string name: [L.t("Новий місяць"), L.t("Молодий серп"), L.t("Перша чверть"), L.t("Місяць росте"), L.t("Повня"), L.t("Місяць спадає"), L.t("Остання чверть"), L.t("Старий серп")][Math.round(now * 8) % 8]
    readonly property int full: Math.round(((1.5 - now) % 1) * 29.530588853)
    WgMoonDisc { visible: v.look === "disc"; anchors.centerIn: parent; width: 148; height: 148; phase: v.now; tint: v.accent }
    WgChip { visible: v.look === "chip"; title: v.name; sub: L.t("Світиться ") + Math.round((1 - Math.cos(2 * Math.PI * v.now)) * 50) + "%"
        WgMoonDisc { anchors.fill: parent; phase: v.now; tint: v.accent } }
    Item {
        visible: v.look === "card"; anchors.fill: parent
        WgMoonDisc { x: 22; y: 22; width: 96; height: 96; phase: v.now; tint: v.accent }
        T { x: 138; y: 26; width: 168; text: v.name; font { pixelSize: 19; bold: true } }
        T { x: 138; y: 56; text: L.t("Світиться ") + Math.round((1 - Math.cos(2 * Math.PI * v.now)) * 50) + "%"; opacity: 0.65 }
        T { x: 138; y: 80; width: 168; text: v.full === 0 || v.full >= 29 ? L.t("Повня сьогодні") : L.t("Днів до повні: ") + v.full; color: v.accent; font.bold: true }
    }
    Row {
        visible: v.look === "week"; anchors.centerIn: parent; spacing: 10
        Repeater { model: 7; Column {
            id: wk
            required property int index
            readonly property date day: new Date(v.s.now.getFullYear(), v.s.now.getMonth(), v.s.now.getDate() + index, 21)
            spacing: 10; transform: Appear { delay: wk.index * 60 }
            WgMoonDisc { width: 42; height: 42; phase: v.phase(wk.day.getTime()); tint: v.accent }
            T { width: 42; horizontalAlignment: Text.AlignHCenter; text: v.uk.toString(wk.day, "ddd"); font { pixelSize: 11; bold: wk.index === 0 } opacity: wk.index ? 0.6 : 1 }
        } }
    }
}
