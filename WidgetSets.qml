pragma Singleton
import Quickshell
import QtQuick

// готові набори. Місця задано для екрана 1920×1080, під інший їх перераховує build().
// Віджет: [тип, вигляд, x, y, збільшення, без фону]. look: частини замка, як у LockKit
Singleton {
    readonly property var all: [
        { id: "calm", name: L.t("Тиша"), sub: L.t("Лише час, погода й Місяць"),
            desk: [["clock", "digits", 688, 330, 1.6, true], ["weather", "now", 48, 60, 1, true], ["moon", "disc", 1692, 60, 1, true], ["viz", "bars", 750, 640, 1, true], ["until", "bar", 1540, 930, 1, true]],
            lock: [["weather", "now", 48, 48, 1, true], ["moon", "disc", 1692, 48, 1, true]],
            look: { clock: { look: "bold", y: 0.36 }, date: { y: 0.21 }, music: { x: 0.5, y: 0.62 }, thread: { y: 0.78 }, hint: { y: 0.9 } } },
        { id: "panel", name: L.t("Пульт"), sub: L.t("Залізо, мережа й перемикачі"),
            desk: [["system", "rings", 40, 60, 1.3], ["cpu", "graph", 40, 380, 1.1], ["gpu", "graph", 40, 540, 1.1], ["ram", "graph", 40, 700, 1.1], ["net", "line", 40, 860, 1.1],
                ["clock", "flip", 1540, 60, 1], ["system", "text", 1528, 240, 1.1], ["spaces", "grid", 1616, 490, 1.1], ["toggles", "grid", 1660, 688, 1.1], ["volume", "bar", 1528, 864, 1.1]],
            lock: [["system", "bars", 1528, 60, 1.1], ["net", "bars", 1528, 306, 1.1], ["uptime", "bar", 1572, 480, 1.1]],
            look: { clock: { look: "duo", x: 0.16, y: 0.38 }, date: { x: 0.2, y: 0.12 }, thread: { y: 0.76 }, hint: { y: 0.88 } } },
        { id: "stage", name: L.t("Сцена"), sub: L.t("Платівка, текст пісні й хвиля"),
            desk: [["player", "vinyl", 60, 270, 1.4], ["lyrics", "lines", 60, 700, 1.3], ["viz", "bars", 620, 760, 1.6, true], ["clock", "stack", 1640, 60, 1.2], ["volume", "pill", 1761, 420, 1.1], ["photo", "polaroid", 1420, 80, 0.9]],
            lock: [["lyrics", "now", 661, 850, 1.3, true], ["viz", "ring", 1640, 48, 1, true]],
            look: { clock: { k: 0.8, y: 0.3 }, date: { y: 0.15 }, music: { x: 0.5, y: 0.52, k: 1.3 }, thread: { y: 0.7 }, hint: { hide: true } } },
        { id: "day", name: L.t("Робочий день"), sub: L.t("Справи, фокус, погода й вода"),
            desk: [["clock", "digits", 40, 60, 1.1], ["calendar", "month", 40, 280, 1.2], ["agenda", "list", 40, 640, 1.2], ["weather", "hours", 1439, 60, 1.05], ["forecast", "curve", 1440, 250, 1.1], ["focus", "card", 1496, 460, 1.2], ["water", "drops", 1506, 626, 1.1], ["until", "bar", 1506, 764, 1.1], ["note", "glass", 1572, 906, 1.1]],
            lock: [["agenda", "list", 1553, 48, 1.1], ["weather", "days", 1542, 322, 1.1], ["until", "bar", 1532, 596, 1]],
            look: { clock: { look: "stack", x: 0.16, y: 0.4 }, date: { x: 0.2, y: 0.14 }, thread: { y: 0.76 }, hint: { y: 0.88 } } },
        { id: "space", name: L.t("Космос"), sub: L.t("Місяць, орбіти й світовий час"),
            desk: [["moon", "disc", 70, 80, 1.8, true], ["sun", "arc", 60, 450, 1.2], ["moon", "week", 60, 880, 1.1], ["clock", "words", 720, 360, 1.45, true], ["year", "dots", 760, 640, 1, true], ["time", "orbit", 1490, 80, 1.5], ["world", "row", 1354, 860, 1.1]],
            lock: [["moon", "disc", 834, 40, 1.4, true], ["sun", "line", 48, 48, 1.1, true], ["moon", "week", 1472, 48, 1, true]],
            look: { pill: { hide: true }, clock: { paint: 1, y: 0.51 }, date: { y: 0.33 }, thread: { y: 0.76 }, hint: { y: 0.88 } } }
    ]
    function build(list, w, h) {
        const f = Math.min(w / 1920, h / 1080), now = Date.now().toString(36)
        return list.map((o, i) => {
            const l = WidgetKit.look(o[0], o[1]), k = Math.max(0.5, Math.min(2.5, Math.round(o[4] * f * 20) / 20))
            // відступи від країв лишаються пропорційними
            const x = o[2] / (1920 - l[2] * o[4]) * (w - l[2] * k), y = o[3] / (1080 - l[3] * o[4]) * (h - l[3] * k)
            const out = { id: o[0] + "-" + now + i, type: o[0], look: o[1], x: Math.round(x), y: Math.round(y), k: k }
            if (o[5]) out.bare = true
            return out
        })
    }
}
