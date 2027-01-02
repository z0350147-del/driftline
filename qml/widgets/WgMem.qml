import QtQuick
import QtQuick.Shapes
import qs.qml.core

// оперативна пам'ять докладно: хто її їсть, з чого складається, планка з мікросхемами
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var m: h.more.mem
    readonly property color tint: s.ram > 0.9 ? "#ff6b6b" : accent
    readonly property var apps: m?.apps ?? []
    // процеси перебираємо, лише поки віджет видно
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: v.visible && (v.live || !v.m); onTriggered: v.h.more.askMem() }
    function gb(kb) { return kb >= 1048576 ? (kb / 1048576).toFixed(1) + L.t(" ГБ") : Math.round(kb / 1024) + L.t(" МБ") }
    readonly property string all: m ? gb(m.total) : ""
    function name(id) { return id === "Driftline" ? id : h.appName(id) }
    Loader { anchors.fill: parent; sourceComponent: ({ apps: eaters, mosaic: mosaic, stick: stick, layers: layers })[v.look] ?? null }

    Component { id: eaters; Item {
        T { x: 22; y: 17; text: L.t("Хто їсть пам’ять"); font { pixelSize: 15; bold: true } }
        T { anchors.right: parent.right; anchors.rightMargin: 22; y: 18; text: v.h.label("ram"); color: v.tint; font { pixelSize: 15; bold: true } }
        Column { x: 22; y: 50; spacing: 9
            Repeater { model: 5
                Item { id: r; required property int index; readonly property var a: v.apps[index] ?? null; width: 296; height: 29; opacity: a ? 1 : 0
                    T { width: 200; text: r.a ? v.name(r.a[0]) : "" }
                    T { anchors.right: parent.right; text: r.a ? v.gb(r.a[1]) : ""; opacity: 0.65 }
                    Rectangle { y: 22; width: 296; height: 5; radius: 2.5; color: Theme.fade(0.1)
                        Rectangle { height: 5; radius: 2.5; color: v.tint; opacity: 1 - r.index * 0.13; width: r.a ? Math.max(5, 296 * r.a[1] / v.apps[0][1]) : 0; Behavior on width { NumberAnimation { duration: 600 * Load.k; easing.type: Easing.OutCubic } } } } } } }
    } }
    // що більша програма, то більша плитка
    Component { id: mosaic; Item {
        id: mo
        readonly property var plan: {
            const list = v.apps.slice(0, 6), out = []; let x = 0, y = 0, w = 324, h_ = 204, left = list.reduce((n, a) => n + a[1], 0)
            list.forEach((a, i) => {
                const k = i === list.length - 1 ? 1 : a[1] / left; left -= a[1]
                if (w >= h_) { out.push({ a: a, x: x, y: y, w: w * k, h: h_ }); x += w * k; w -= w * k } else { out.push({ a: a, x: x, y: y, w: w, h: h_ * k }); y += h_ * k; h_ -= h_ * k }
            })
            return out }
        Repeater { model: 6
            Rectangle { id: t; required property int index; readonly property var o: mo.plan[index] ?? null; visible: o !== null
                x: 13 + (o?.x ?? 0); y: 13 + (o?.y ?? 0); width: Math.max(0, (o?.w ?? 0) - 5); height: Math.max(0, (o?.h ?? 0) - 5); radius: Math.min(14, width / 3, height / 3); clip: true
                color: Qt.alpha(v.tint, 0.95 - index * 0.14)
                readonly property color ink: index < 3 ? Theme.bg : Theme.text
                Behavior on width { NumberAnimation { duration: 500 * Load.k; easing.type: Easing.OutCubic } } Behavior on height { NumberAnimation { duration: 500 * Load.k; easing.type: Easing.OutCubic } }
                T { x: 10; y: 8; width: parent.width - 16; visible: parent.width > 48 && parent.height > 26; color: t.ink; text: t.o ? v.name(t.o.a[0]) : ""; font { pixelSize: t.index ? 12 : 16; bold: true } }
                T { x: 10; y: t.index ? 24 : 30; width: parent.width - 16; visible: parent.width > 48 && parent.height > 44; color: t.ink; opacity: 0.75; text: t.o ? v.gb(t.o.a[1]) : ""; font.pixelSize: t.index ? 11 : 13 } } }
    } }
    // планка: вісім мікросхем заповнюються одна за одною
    Component { id: stick; Item {
        T { x: 24; y: 16; text: L.t("Оперативна пам’ять"); font { pixelSize: 15; bold: true } }
        T { anchors.right: parent.right; anchors.rightMargin: 24; y: 16; text: v.s.ramText + (v.all ? " / " + v.all : ""); opacity: 0.7; font.pixelSize: 14 }
        Rectangle { x: 24; y: 48; width: 372; height: 74; radius: 7; color: Qt.alpha(v.tint, 0.2); border { width: 1; color: Qt.alpha(v.tint, 0.45) }
            Repeater { model: 8
                Rectangle { id: chip; required property int index; x: 12 + index * 38 + (index > 3 ? 48 : 0); y: 13; width: 32; height: 48; radius: 4; color: Theme.fade(0.14)
                    readonly property real part: Math.max(0, Math.min(1, v.s.ram * 8 - index))
                    Rectangle { anchors.bottom: parent.bottom; width: 32; radius: 4; height: 48 * chip.part; color: v.tint; Behavior on height { NumberAnimation { duration: 700 * Load.k; easing.type: Easing.OutCubic } } } } }
            T { anchors.centerIn: parent; width: 44; horizontalAlignment: Text.AlignHCenter; text: v.h.label("ram"); font { pixelSize: 15; bold: true } } }
        // контакти з вирізом, як у справжньої
        Row { x: 36; y: 125; spacing: 4; Repeater { model: 35; Rectangle { required property int index; width: 6; height: 11; radius: 1.5; color: v.tint; opacity: index === 19 ? 0 : 0.75 } } }
    } }
    // з чого складається: програми, кеш, вільна, окремо підкачка
    Component { id: layers; Item {
        id: la
        readonly property var parts: { const m = v.m; if (!m) return []; const used = m.total - m.free - m.cache; return [[L.t("Програми"), used, v.tint, 1], [L.t("Кеш"), m.cache, v.tint, 0.42], [L.t("Вільна"), m.free, Theme.text, 0.14]] }
        T { x: 24; y: 13; text: v.h.label("ram"); font { family: Theme.display; pixelSize: 34; weight: 800 } }
        T { anchors.right: parent.right; anchors.rightMargin: 24; y: 27; text: v.all ? "/ " + v.all : ""; opacity: 0.6; font.pixelSize: 14 }
        Row { x: 24; y: 66; spacing: 4; Repeater { model: la.parts; Rectangle { required property var modelData; width: Math.max(6, 284 * modelData[1] / v.m.total); height: 34; radius: 9; color: modelData[2]; opacity: modelData[3]; Behavior on width { NumberAnimation { duration: 600 * Load.k } } } } }
        Column { x: 24; y: 113; spacing: 6
            Repeater { model: la.parts.concat(v.m?.swap ? [[L.t("Підкачка"), v.m.swapped, "transparent", 1]] : [])
                Item { id: l; required property var modelData; width: 292; height: 19
                    Rectangle { y: 4; width: 11; height: 11; radius: 4; color: l.modelData[2]; opacity: l.modelData[3]; border { width: l.modelData[2] === "transparent" ? 1.5 : 0; color: Theme.fade(0.5) } }
                    T { x: 22; text: l.modelData[0] } T { anchors.right: parent.right; text: v.gb(l.modelData[1]); font.bold: true } } } }
    } }
}
