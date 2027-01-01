import QtQuick
import qs.qml.core

// день, місяць і найближчі справи
Ios {
    id: v
    readonly property string key: s.agenda.key(s.now)
    readonly property var next: {
        const n = key + Qt.formatTime(s.now, "HH:mm")
        return s.agenda.items.filter(i => !i.done && i.day + (i.time || "99") >= n).sort((a, b) => (a.day + (a.time || "99")).localeCompare(b.day + (b.time || "99")))
    }
    readonly property var today: next.filter(i => i.day === key)
    function when(i) { return (i.day === key ? "" : L.loc.toString(new Date(i.day + "T12:00"), "d MMM") + (i.time ? ", " : "")) + (i.time || (i.day === key ? L.t("увесь день") : "")) }
    component Event: Item {
        id: e
        property var o
        property bool full: false
        height: full ? 36 : 17
        Rectangle { width: 3; height: parent.height - 2; y: 1; radius: 1.5; color: v.tone("orange") }
        T { x: 9; width: parent.width - 9; color: v.ink; maximumLineCount: 1; text: e.o.text; font { pixelSize: 12; weight: 600 } }
        T { visible: e.full; x: 9; y: 18; width: parent.width - 9; color: v.soft(0.55); text: v.when(e.o); font.pixelSize: 11 }
    }
    component Day: Item {
        T { width: parent.width; color: v.tone("red"); text: L.loc.toString(v.s.now, "dddd").toUpperCase(); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8; font { pixelSize: 12; weight: 700 } }
        T { y: 11; x: -2; color: v.ink; text: v.s.now.getDate(); font { pixelSize: 46; weight: 300 } }
    }
    Item { visible: v.look === "small"; anchors.fill: parent; anchors.margins: 18
        Day { width: parent.width }
        T { visible: !v.today.length; y: 92; width: parent.width; height: 42; verticalAlignment: Text.AlignBottom; color: v.soft(0.55); text: L.t("Сьогодні подій більше немає"); wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 12 }
        Column { y: 78; width: parent.width; spacing: 4; Repeater { model: v.look === "small" ? v.today.slice(0, v.today.length === 1 ? 1 : 2) : []
            Event { required property var modelData; required property int index; o: modelData; width: parent.width; full: v.today.length === 1 } } } }
    Item { visible: v.look === "next"; anchors.fill: parent; anchors.margins: 18
        Day { width: 124 }
        T { y: 92; width: 124; height: 42; verticalAlignment: Text.AlignBottom; color: v.soft(0.55); text: v.cap(L.loc.standaloneMonthName(v.s.now.getMonth())) + " " + v.s.now.getFullYear(); font.pixelSize: 12 }
        T { visible: !v.next.length; x: 140; width: 184; height: parent.height; verticalAlignment: Text.AlignVCenter; color: v.soft(0.55); text: L.t("Попереду вільно"); font.pixelSize: 13 }
        Column { x: 140; y: 2; width: 184; spacing: 11; Repeater { model: v.look === "next" ? v.next.slice(0, 3) : []; Event { required property var modelData; o: modelData; width: parent.width; full: true } } } }
    // місяць із понеділка
    Item { id: mo; visible: v.look === "month"; anchors.fill: parent
        readonly property int y0: v.s.now.getFullYear()
        readonly property int m0: v.s.now.getMonth()
        readonly property int lead: (new Date(y0, m0, 1).getDay() + 6) % 7
        readonly property int days: new Date(y0, m0 + 1, 0).getDate()
        readonly property real step: lead + days > 35 ? 17 : 20
        T { x: 18; y: 13; width: 134; color: v.tone("red"); text: L.loc.standaloneMonthName(v.s.now.getMonth()).toUpperCase(); font { pixelSize: 11; weight: 700 } }
        Repeater { model: v.look === "month" ? 7 : 0; T { required property int index; x: 15 + index * 20; y: 30; width: 20; horizontalAlignment: Text.AlignHCenter; color: v.soft(index > 4 ? 0.4 : 0.6); text: L.loc.dayName((index + 1) % 7, Locale.NarrowFormat); font { pixelSize: 9; weight: 700 } } }
        Repeater { model: v.look === "month" ? mo.days : 0
            Item { id: c; required property int index
                readonly property int at: mo.lead + index
                readonly property bool now: index + 1 === v.s.now.getDate()
                x: 15 + at % 7 * 20; y: 46 + Math.floor(at / 7) * mo.step; width: 20; height: mo.step
                Rectangle { visible: c.now; anchors.centerIn: parent; width: 17; height: 17; radius: 8.5; color: v.glass ? "#ffffff" : v.tone("red") }
                T { anchors.centerIn: parent; text: c.index + 1; color: c.now ? v.glass ? "#1c1c1e" : v.real ? "#ffffff" : Theme.bg : v.soft(c.at % 7 > 4 ? 0.5 : 1); font { pixelSize: 10; weight: 600 } } } } }
}
