pragma Singleton
import Quickshell
import QtQuick
import qs.qml.core

// готові набори. Місця задано для екрана 1920×1080, під інший їх перераховує build().
// Віджет: [тип, вигляд, x, y, збільшення, без фону]. look: частини екрана блокування, як у LockKit
Singleton {
    readonly property var desks: [
        { id: "swell", name: L.t("Хвиля"), sub: L.t("Великий день, скляні плашки й жива хвиля"),
            desk: [["clock", "poster", 460, 230, 1, true], ["weather", "chip", 520, 540, 1], ["moon", "chip", 820, 540, 1], ["until", "chip", 1120, 540, 1], ["viz", "wave", 0, 824, 1.6, true]] },
        { id: "hour", name: L.t("Великий час"), sub: L.t("Час на пів екрана, решта по кутках"),
            desk: [["clock", "big", 460, 250, 1, true], ["weather", "chip", 40, 952, 1], ["until", "chip", 1600, 952, 1], ["player", "strip", 790, 960, 1]] },
        { id: "deck", name: L.t("Великий плеєр"), sub: L.t("Великий плеєр, рядок пісні й хвиля"),
            desk: [["clock", "chip", 40, 60, 1], ["weather", "chip", 1600, 60, 1], ["lyrics", "now", 592, 300, 1.6, true], ["player", "wide", 544, 520, 1.3], ["viz", "wave", 0, 824, 1.6, true]] },
        { id: "sky", name: L.t("Погода"), sub: L.t("Велика температура, години, сонце й Місяць"),
            desk: [["weather", "big", 100, 170, 1, true], ["weather", "hours", 100, 490, 1.2], ["sun", "arc", 100, 702, 1.2], ["moon", "chip", 480, 702, 1], ["clock", "chip", 480, 810, 1]] },
        { id: "iron", name: L.t("День і комп’ютер"), sub: L.t("День ліворуч, під ним залізо"),
            desk: [["clock", "left", 100, 170, 1, true], ["cpu", "chip", 100, 540, 1], ["gpu", "chip", 400, 540, 1], ["ram", "chip", 100, 648, 1], ["temp", "chip", 400, 648, 1], ["disk", "chip", 100, 756, 1], ["weather", "chip", 400, 756, 1]] },
        { id: "corner", name: L.t("Куток"), sub: L.t("Усе внизу, шпалеру видно всю"),
            desk: [["clock", "left", 80, 712, 1, true], ["weather", "chip", 1000, 952, 1], ["moon", "chip", 1300, 952, 1], ["until", "chip", 1600, 952, 1]] },
        { id: "calm", name: L.t("Лише головне"), sub: L.t("Лише час, погода й Місяць"),
            desk: [["clock", "digits", 688, 330, 1.6, true], ["weather", "now", 48, 60, 1, true], ["moon", "disc", 1692, 60, 1, true], ["viz", "bars", 750, 640, 1, true], ["until", "bar", 1540, 930, 1, true]] },
        { id: "panel", name: L.t("Стан комп’ютера"), sub: L.t("Залізо, мережа й перемикачі"),
            desk: [["system", "rings", 40, 60, 1.3], ["cpu", "graph", 40, 380, 1.1], ["gpu", "graph", 40, 540, 1.1], ["ram", "graph", 40, 700, 1.1], ["net", "line", 40, 860, 1.1],
                ["clock", "flip", 1540, 60, 1], ["system", "text", 1528, 240, 1.1], ["spaces", "grid", 1616, 490, 1.1], ["toggles", "grid", 1660, 688, 1.1], ["volume", "bar", 1528, 864, 1.1]] },
        { id: "stage", name: L.t("Музика"), sub: L.t("Платівка, текст пісні й хвиля"),
            desk: [["player", "vinyl", 60, 270, 1.4], ["lyrics", "lines", 60, 700, 1.3], ["viz", "bars", 620, 760, 1.6, true], ["clock", "stack", 1640, 60, 1.2], ["volume", "pill", 1761, 420, 1.1], ["photo", "polaroid", 1420, 80, 0.9]] },
        { id: "day", name: L.t("Робочий день"), sub: L.t("Справи, фокус і погода"),
            desk: [["clock", "digits", 40, 60, 1.1], ["calendar", "month", 40, 280, 1.2], ["agenda", "list", 40, 640, 1.2], ["weather", "hours", 1439, 60, 1.05], ["forecast", "curve", 1440, 250, 1.1], ["focus", "card", 1496, 460, 1.2], ["until", "bar", 1506, 626, 1.1], ["note", "glass", 1572, 768, 1.1]] },
        { id: "space", name: L.t("Космос"), sub: L.t("Місяць, орбіти й світовий час"),
            desk: [["moon", "disc", 70, 80, 1.8, true], ["sun", "arc", 60, 450, 1.2], ["moon", "week", 60, 880, 1.1], ["clock", "words", 720, 360, 1.45, true], ["year", "dots", 760, 640, 1, true], ["time", "orbit", 1490, 80, 1.5], ["world", "row", 1354, 860, 1.1]] },
        { id: "board", name: L.t("Табло"), sub: L.t("Чорні панелі з крапок, як на вокзалі"),
            desk: [["board", "time", 80, 137, 1.3], ["board", "date", 631, 137, 1.3], ["board", "ram", 80, 413, 1.3], ["board", "load", 356, 413, 1.3], ["board", "music", 80, 689, 1.3], ["board", "weather", 631, 689, 1.3]] },
        { id: "shapes", name: L.t("Фігури"), sub: L.t("Кольорові форми замість карток"),
            desk: [["shape", "clock", 744, 150, 1.8], ["shape", "date", 420, 300, 1.25], ["shape", "ram", 1225, 296, 1.25], ["shape", "weather", 300, 690, 1.2], ["player", "block", 740, 670, 1.05], ["shape", "load", 1215, 690, 1.1]] },
        { id: "ios", name: L.t("Як на айфоні"), sub: L.t("Охайні картки двома стовпчиками"),
            desk: [["iosWeather", "medium", 60, 92, 1.1], ["iosClock", "small", 60, 301, 1.1], ["iosCalendar", "small", 269, 301, 1.1], ["iosMusic", "medium", 60, 510, 1.1], ["iosRings", "small", 60, 719, 1.1], ["iosTasks", "small", 269, 719, 1.1],
                ["iosPhoto", "large", 1464, 92, 1.1], ["iosPower", "pcwide", 1464, 510, 1.1], ["iosCalendar", "month", 1464, 719, 1.1], ["iosControl", "small", 1673, 719, 1.1]] }
    ]
    readonly property var locks: [
        { id: "dawn", name: L.t("День і хвиля"), sub: L.t("Великий день, час і жива хвиля"),
            lock: [["clock", "poster", 460, 290, 1, true], ["viz", "wave", 0, 824, 1.6, true]],
            look: { clock: { hide: true }, date: { hide: true }, music: { x: 0.5, y: 0.65 }, thread: { hide: true }, hint: { hide: true } } },
        { id: "huge", name: L.t("Великий час"), sub: L.t("Цифри на весь екран, погода й Місяць у кутках"),
            lock: [["clock", "big", 235, 200, 1.45, true], ["weather", "chip", 40, 48, 1], ["moon", "chip", 1600, 48, 1]],
            look: { clock: { hide: true }, date: { hide: true }, thread: { y: 0.8 }, hint: { y: 0.91 } } },
        { id: "today", name: L.t("Сьогодні"), sub: L.t("День ліворуч, погода праворуч"),
            lock: [["clock", "left", 110, 330, 1, true], ["weather", "big", 1120, 330, 1, true], ["weather", "hours", 1120, 610, 1.3]],
            look: { clock: { hide: true }, date: { hide: true }, thread: { hide: true }, hint: { y: 0.91 } } },
        { id: "concert", name: L.t("Плеєр посередині"), sub: L.t("Великий плеєр, рядок пісні й хвиля"),
            lock: [["clock", "chip", 40, 48, 1], ["weather", "chip", 1600, 48, 1], ["lyrics", "now", 615, 210, 1.5, true], ["player", "wide", 512, 440, 1.4], ["viz", "wave", 0, 824, 1.6, true]],
            look: { clock: { hide: true }, date: { hide: true }, thread: { hide: true }, hint: { hide: true } } },
        { id: "night", name: L.t("Місячна ніч"), sub: L.t("Великий Місяць, під ним час"),
            lock: [["moon", "disc", 780, 110, 2, true], ["clock", "big", 560, 520, 0.8, true]],
            look: { clock: { hide: true }, date: { hide: true }, thread: { hide: true }, hint: { y: 0.9 } } },
        { id: "bare", name: L.t("Лише день і час"), sub: L.t("Усе в кутку, шпалеру видно всю"),
            lock: [["clock", "left", 80, 610, 1, true]],
            look: { pill: { hide: true }, clock: { hide: true }, date: { hide: true }, thread: { hide: true }, hint: { hide: true } } },
        { id: "iron", name: L.t("День і комп’ютер"), sub: L.t("Час ліворуч, угорі процесор і температура"),
            lock: [["cpu", "chip", 1300, 48, 1], ["temp", "chip", 1600, 48, 1]],
            look: { clock: { look: "stack", x: 0.16, y: 0.4 }, date: { x: 0.2, y: 0.14 }, thread: { y: 0.76 }, hint: { y: 0.88 } } },
        { id: "calm", name: L.t("Лише головне"), sub: L.t("Час, погода й Місяць"),
            lock: [["weather", "now", 48, 48, 1, true], ["moon", "disc", 1692, 48, 1, true]],
            look: { clock: { look: "bold", y: 0.36 }, date: { y: 0.21 }, music: { x: 0.5, y: 0.62 }, thread: { y: 0.78 }, hint: { y: 0.9 } } },
        { id: "panel", name: L.t("Стан комп’ютера"), sub: L.t("Навантаження, мережа й час роботи"),
            lock: [["system", "bars", 1528, 60, 1.1], ["net", "bars", 1528, 306, 1.1], ["uptime", "bar", 1572, 480, 1.1]],
            look: { clock: { look: "duo", x: 0.16, y: 0.38 }, date: { x: 0.2, y: 0.12 }, thread: { y: 0.76 }, hint: { y: 0.88 } } },
        { id: "stage", name: L.t("Музика"), sub: L.t("Плеєр під годинником і текст пісні"),
            lock: [["lyrics", "now", 661, 850, 1.3, true], ["viz", "ring", 1640, 48, 1, true]],
            look: { clock: { k: 0.8, y: 0.3 }, date: { y: 0.15 }, music: { x: 0.5, y: 0.52, k: 1.3 }, thread: { y: 0.7 }, hint: { hide: true } } },
        { id: "day", name: L.t("Робочий день"), sub: L.t("Справи, погода й скільки лишилось"),
            lock: [["agenda", "list", 1553, 48, 1.1], ["weather", "days", 1542, 322, 1.1], ["until", "bar", 1532, 596, 1]],
            look: { clock: { look: "stack", x: 0.16, y: 0.4 }, date: { x: 0.2, y: 0.14 }, thread: { y: 0.76 }, hint: { y: 0.88 } } },
        { id: "space", name: L.t("Космос"), sub: L.t("Місяць, його тиждень і сонце"),
            lock: [["moon", "disc", 834, 40, 1.4, true], ["sun", "line", 48, 48, 1.1, true], ["moon", "week", 1472, 48, 1, true]],
            look: { pill: { hide: true }, clock: { paint: 1, y: 0.51 }, date: { y: 0.33 }, thread: { y: 0.76 }, hint: { y: 0.88 } } }
    ]
    function list(set, lock, w, h) { return build(lock ? set.lock : set.desk, w, h) }
    // годинник міг бути вимкнений старим налаштуванням, тому кажемо прямо
    function face(set) { return Object.assign({}, set.look, { clock: Object.assign({ hide: false }, set.look.clock), date: Object.assign({ hide: false }, set.look.date) }) }

    // ── що стоїть зараз і як повернути своє ──
    function flat(o) { return Array.isArray(o) ? "[" + o.map(flat).join() + "]" : o && typeof o === "object" ? "{" + Object.keys(o).sort().map(k => k + ":" + flat(o[k])).join() + "}" : String(o) }
    function plain(l) { return JSON.parse(JSON.stringify(l ?? [])) }
    function sign(l, look) { return flat(WidgetKit.norm(plain(l)).map(o => [o.type, o.look, o.x, o.y, o.k, o.bare === true, o.text ?? ""].concat(o.paint ? [o.paint] : []))) + (look ? flat(plain(look)) : "") }
    function now(cfg, lock) { return lock ? sign(cfg.lockWidgets, cfg.lockLook ?? {}) : sign(cfg.widgets) }
    function mark(set, lock, w, h) { return sign(list(set, lock, w, h), lock ? face(set) : null) }
    function worn(cfg, lock, w, h) { const n = now(cfg, lock), z = (lock ? cfg.lockSize : cfg.deskSize) ?? []; return (lock ? locks : desks).find(s => mark(s, lock, z[0] || w, z[1] || h) === n) ?? null }
    // своя розкладка лежить окремо: можна приміряти хоч усі набори підряд і повернутись до неї
    function mine(cfg, lock) { const b = lock ? cfg.lockBefore : cfg.deskBefore; return b?.list && sign(b.list, lock ? b.look ?? {} : null) !== now(cfg, lock) ? b : null }
    function wear(set, lock, cfg, w, h, save) {
        if (!worn(cfg, lock, w, h)) save(lock ? "lockBefore" : "deskBefore", lock ? { list: plain(cfg.lockWidgets), look: plain(cfg.lockLook ?? {}), size: plain(cfg.lockSize) } : { list: plain(cfg.widgets), size: plain(cfg.deskSize) })
        save(lock ? "lockWidgets" : "widgets", list(set, lock, w, h))
        if (lock) save("lockLook", face(set))
    }
    function back(cfg, lock, save) {
        const b = plain(mine(cfg, lock)); if (!b.list) return
        save(lock ? "lockWidgets" : "widgets", b.list); if (b.size?.length === 2) save(lock ? "lockSize" : "deskSize", b.size); if (lock) save("lockLook", b.look ?? {})
    }
    function build(list, w, h) {
        const f = Math.min(w / 1920, h / 1080), now = Date.now().toString(36)
        return list.map((o, i) => {
            const l = WidgetKit.look(o[0], o[1]), wide = l[2] * o[4] >= 1920, k = wide ? w / l[2] : Math.max(0.5, Math.min(2.5, Math.round(o[4] * f * 20) / 20))   // на всю ширину: без округлення
            // відступи від країв лишаються пропорційними
            const x = o[2] / (1920 - l[2] * o[4]) * (w - l[2] * k) || 0, y = o[3] / (1080 - l[3] * o[4]) * (h - l[3] * k)
            const out = { id: o[0] + "-" + now + i, type: o[0], look: o[1], x: Math.round(x), y: Math.round(y), k: k }
            if (o[5]) out.bare = true
            return out
        })
    }
}
