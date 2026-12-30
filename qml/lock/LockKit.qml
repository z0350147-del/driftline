pragma Singleton
import Quickshell
import QtQuick
import qs.qml.core

// частини замка: де стоять, як звуться і що в них можна міняти. Те саме читають і замок, і редактор.
// Збережене лежить у cfg.lockLook: { id: { x, y (частка екрана, центр), k, hide, paint, look, text } }
Singleton {
    // scene: 0 перший екран, 1 екран пароля, 2 обидва. need: сховати не можна. tall: рухається лише вгору-вниз
    readonly property var parts: [
        { id: "pill", name: L.t("Значок блокування"), scene: 2 },
        { id: "date", name: L.t("Дата"), scene: 0, paint: true },
        { id: "clock", name: L.t("Годинник"), scene: 0, paint: true, looks: [["thin", L.t("Тонкий")], ["bold", L.t("Жирний")], ["stack", L.t("Стовпчик")], ["duo", L.t("Двоколірний")]] },
        { id: "thread", name: L.t("Світна лінія"), scene: 0, tall: true },
        { id: "hint", name: L.t("Підказка"), scene: 0, paint: true, words: L.t("Натисни будь-яку клавішу або клікни") },
        { id: "dateIn", name: L.t("Дата"), scene: 1 },
        { id: "clockIn", name: L.t("Годинник"), scene: 1 },
        { id: "face", name: L.t("Фото профілю"), scene: 1 },
        { id: "hello", name: L.t("Привітання"), scene: 1, paint: true, words: L.t("Порожньо: вітання за часом доби") },
        { id: "tag", name: L.t("Підпис"), scene: 1, paint: true, words: L.t("Порожньо: підпис із профілю") },
        { id: "pass", name: L.t("Поле пароля"), scene: 1, need: true },
        { id: "music", name: L.t("Плеєр"), scene: 2 },
        { id: "power", name: L.t("Вимкнення і сон"), scene: 2 }
    ]
    readonly property var none: ({})
    function part(id) { return parts.find(p => p.id === id) }
    function saved(cfg, id) { return (cfg?.lockLook ?? none)[id] ?? none }
    function look(cfg) { return saved(cfg, "clock").look ?? "thin" }
    // розмір без збільшення
    function box(cfg, id) {
        if (id === "clock" || id === "clockIn") return ({ thin: [634, 264], bold: [726, 264], stack: [330, 460], duo: [330, 460] })[look(cfg)] ?? [634, 264]
        return ({ pill: [200, 42], date: [560, 40], dateIn: [560, 40], thread: [800, 90], hint: [440, 58], face: [240, 240], hello: [520, 42], tag: [420, 26], pass: [560, 180], music: [390, 96], power: [292, 116] })[id]
    }
    // типове місце: центр і масштаб
    function base(cfg, id, w, h) {
        const two = box(cfg, "clock")[1] > 300
        return ({ pill: [w / 2, 37, 1], date: [w / 2, h * 0.165 + 18, 1], clock: [w / 2, h * 0.205 + 132 + (two ? 40 : 0), two ? 0.8 : 1], thread: [w / 2, h * 0.72, 1], hint: [w / 2, h * 0.72 + 91, 1],
            dateIn: [w / 2, 87, 0.6], clockIn: [w / 2, two ? 164 : 147, two ? 0.27 : 0.36], face: [w / 2, h * 0.37, 1], hello: [w / 2, h * 0.49 + 18, 1], tag: [w / 2, h * 0.49 + 55, 1],
            pass: [w / 2, h * 0.62 + 50, 1], music: [223, h - 76, 1], power: [w - 166, h - 74, 1] })[id]
    }
    // де частина стоїть насправді. За край екрана не випускаємо: поле пароля мусить бути видно завжди
    function at(cfg, id, w, h) {
        const o = saved(cfg, id), b = base(cfg, id, w, h), p = part(id), z = box(cfg, id)
        const my = Math.max(0.5, Math.min(2, Number(o.k) || 1)), k = b[2] * my
        const keep = (v, half, full) => Math.max(Math.min(half, full / 2), Math.min(full - Math.min(half, full / 2), v))
        const moved = o.x !== undefined, px = moved && !p.tall ? o.x * w : b[0], py = o.y !== undefined ? o.y * h : b[1]
        const gone = id === "clock" || id === "date" ? cfg?.lockClock === false : id === "music" && (cfg?.lockWidgets ?? []).some(x => x.type === "player")
        return { x: keep(px, z[0] * k / 2, w), y: keep(py, z[1] * k / 2, h), k: k, my: my, w: z[0], h: z[1], hide: p.need ? false : o.hide ?? gone, paint: o.paint ?? 0, text: o.text ?? "" }
    }
    // те саме на екрані пароля: плеєр, кнопки чи значок, що стали б на поле, фото або привітання, відходять у вільний кут
    function aside(cfg, id, w, h) {
        const a = at(cfg, id, w, h), order = ["pill", "power", "music"], n = order.indexOf(id)
        if (n < 0) return a
        const taken = parts.filter(p => p.scene === 1).map(p => at(cfg, p.id, w, h)).concat(order.slice(0, n).map(i => aside(cfg, i, w, h))).filter(p => !p.hide)
        const hits = (x, y) => taken.some(p => Math.abs(p.x - x) < (p.w * p.k + a.w * a.k) / 2 + 10 && Math.abs(p.y - y) < (p.h * p.k + a.h * a.k) / 2 + 6)
        if (!hits(a.x, a.y)) return a
        const l = 28 + a.w * a.k / 2, t = 28 + a.h * a.k / 2
        const spot = (id === "power" ? [[w - l, h - t], [l, h - t]] : [[l, h - t], [w - l, h - t]]).concat([[l, t], [w - l, t]]).find(s => !hits(s[0], s[1]))
        return spot ? Object.assign({}, a, { x: spot[0], y: spot[1] }) : a
    }
    function second(a) { return Qt.hsla(((a.hslHue < 0 ? 0 : a.hslHue) + 0.7) % 1, 0.7, 0.72, 1) }
    // 0 білий, 1 акцент, 2 другий колір
    function ink(n, a) { return n === 1 ? a : n === 2 ? second(a) : "#ffffff" }
    // нова версія lockLook зі зміненою частиною; порожні записи не тримаємо
    function patch(all, id, p) {
        const out = Object.assign({}, all ?? {}), o = Object.assign({}, out[id] ?? {}, p)
        for (const k in o) if (o[k] === undefined) delete o[k]
        if (Object.keys(o).length) out[id] = o; else delete out[id]
        return out
    }
}
