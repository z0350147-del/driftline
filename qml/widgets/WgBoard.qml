import QtQuick
import Quickshell.Widgets
import qs.qml.core

// «Табло»: чорні панелі з крапок, як на вокзалі. Без картки лишаються самі крапки
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property color ink: "#f4f4f5"
    readonly property var x_: h.wx
    component Tag: T { color: v.ink; opacity: 0.6; font { pixelSize: 13; letterSpacing: 0.4 } }
    // смужка з крапок: два рядки по n
    function bar(val, n, hot) { const k = val > 0 ? Math.max(1, Math.round(Math.min(1, val) * n)) : 0, r = (hot ? "*" : "#").repeat(k) + " ".repeat(n - k); return [r, r] }
    Rectangle { anchors.fill: parent; visible: v.d?.bare !== true; radius: 26; color: "#0b0b0d"; border { width: 1; color: "#1fffffff" } }
    Loader { anchors.fill: parent; sourceComponent: ({ time: time, date: date, ram: ram, load: load, music: music, weather: weather })[v.look] ?? null }

    Component { id: time; Item {
        Tag { x: 28; y: 20; text: L.loc.toString(v.s.now, "dddd") }
        Tag { anchors.right: parent.right; anchors.rightMargin: 28; y: 20; text: L.loc.toString(v.s.now, "d MMMM") }
        WgDots { id: big; anchors.horizontalCenter: parent.horizontalCenter; y: 48; step: 13.5; tint: v.accent
            readonly property string t: Qt.formatTime(v.s.now, "HH:mm")
            // двокрапка акцентом
            rows: { const a = type(t.slice(0, 2)), b = type(":", "*"), c = type(t.slice(3)); return a.map((r, i) => r + " " + b[i] + " " + c[i]) } }
        // хвилина: крапка на кожні дві секунди
        WgDots { x: 28; y: 160; step: 352 / 30; tint: v.accent; property int n: 0; Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: v.visible && v.live; onTriggered: { const t = new Date(); parent.n = Math.floor(t.getSeconds() / 2); interval = Math.max(200, 2010 - (t.getSeconds() % 2) * 1000 - t.getMilliseconds()) } }
            rows: ["#".repeat(n) + "*" + " ".repeat(29 - n)] }
    } }
    Component { id: date; Item {
        Tag { x: 22; y: 20; width: 152; text: L.loc.toString(v.s.now, "dddd") }
        WgDots { anchors.horizontalCenter: parent.horizontalCenter; y: 52; step: 12; tint: v.accent; rows: type(Qt.formatDate(v.s.now, "dd"), "*") }
        Tag { x: 22; y: 156; width: 152; text: L.loc.toString(v.s.now, "MMMM yyyy") }
    } }
    // сто крапок: кожна це відсоток пам'яті
    Component { id: ram; Item {
        Tag { x: 32; y: 16; text: L.t("Пам’ять") }
        T { anchors.right: parent.right; anchors.rightMargin: 32; y: 13; text: Math.round(v.s.ram * 100) + "%"; color: v.ink; font { pixelSize: 17; bold: true } }
        WgDots { x: 32; y: 45; step: 13.2; tint: v.s.ram > 0.9 ? "#ff6b6b" : v.accent
            readonly property int n: Math.round(v.s.ram * 100)
            rows: { const o = []; for (let y = 9; y >= 0; y--) { const k = Math.max(0, Math.min(10, n - y * 10)); o.push("*".repeat(k) + " ".repeat(10 - k)) } return o } }
    } }
    Component { id: load; Item {
        Repeater { model: ["cpu", "gpu", "temp", "disk"]
            Item { id: row; required property string modelData; required property int index; x: 28; y: 21 + index * 40; width: 352; height: 34
                readonly property real val: v.h.value(modelData)
                Tag { width: 110; anchors.verticalCenter: parent.verticalCenter; text: WidgetKit.type(row.modelData).name }
                WgDots { x: 116; anchors.verticalCenter: parent.verticalCenter; step: 9; tint: row.val > 0.9 ? "#ff6b6b" : v.accent; rows: v.bar(row.val, 20, row.index === 0 || row.val > 0.9) }
                T { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: v.h.label(row.modelData); color: v.ink; font { pixelSize: 14; bold: true } } } }
    } }
    Component { id: music; Item {
        readonly property var p: v.s.player
        WgDots { x: 28; y: 24; step: 11; tint: v.accent
            readonly property var lv: v.s.levels
            rows: { const n = lv.length, o = []; for (let y = 8; y >= 0; y--) { let r = ""; for (let x = 0; x < 32; x++) { const a = n ? Math.round(Math.min(1, (lv[Math.floor(x * n / 32)] ?? 0) / 100) * 9) : 0; r += y === 0 && !a ? "-" : y < a ? y === a - 1 ? "*" : "#" : " " } o.push(r) } return o } }
        T { x: 28; y: 136; width: 352; color: v.ink; text: Song.title(parent.p) || L.t("Нічого не грає"); maximumLineCount: 1; font { pixelSize: 15; bold: true } }
        Tag { x: 28; y: 158; width: 352; text: Song.artist(parent.p); maximumLineCount: 1 }
    } }
    Component { id: weather; Item {
        id: we
        readonly property int code: v.x_?.current?.weather_code ?? 3
        readonly property bool night: v.x_ ? v.x_.current.is_day === 0 : false
        readonly property var cloud: ["    ###    ", "  ##   ##  ", " #       # ", "#         #", " ######### "]
        readonly property var pic: code === 0 && night ? ["    ***    ", "   **      ", "  **       ", "  **       ", "  ***    * ", "   ******  ", "     **    "]
            : code === 0 ? ["  *  *  *  ", "    ***    ", "   *****   ", " * ***** * ", "   *****   ", "    ***    ", "  *  *  *  "]
            : code < 50 ? cloud.concat(code < 4 ? ["           ", "           "] : ["  -------  ", "    -----  "])
            : cloud.concat(code >= 95 ? ["     **    ", "    **     "] : code >= 70 && code < 80 || code === 85 || code === 86 ? ["  *   *  * ", "    *   *  "] : ["  *  *  *  ", " *  *  *   "])
        WgDots { x: 24; y: 24; step: 8; tint: v.accent; off: 0.07; rows: we.pic }
        WgDots { x: 24; y: 92; step: Math.min(8, 148 / nx); tint: v.accent; off: 0.07; rows: type(String(v.s.temp).replace(/C/, "").replace(/−/, "-").replace(/\+/, "")) }
        Tag { x: 24; y: 160; width: 148; text: v.s.sky }
    } }
}
