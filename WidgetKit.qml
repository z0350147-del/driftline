pragma Singleton
import Quickshell
import QtQuick

// каталог віджетів. Вигляд: [код, назва, ширина, висота, круглий]
Singleton {
    readonly property var cats: [L.t("Час"), L.t("Медіа"), L.t("Система"), L.t("Інфо"), L.t("Особисте")]
    readonly property var types: [
        { id: "clock", name: L.t("Годинник"), cat: 0, looks: [["digits", L.t("Цифри"), 340, 180], ["stack", L.t("Стовпчик"), 200, 270], ["flip", L.t("Табло"), 340, 160], ["words", L.t("Словами"), 330, 160], ["ring", L.t("Секунди"), 220, 220, true]] },
        { id: "analog", name: L.t("Стрілки"), cat: 0, looks: [["classic", L.t("Класика"), 220, 220, true], ["arcs", L.t("Дуги"), 220, 220, true], ["numbers", L.t("З цифрами"), 220, 220, true]] },
        { id: "calendar", name: L.t("Календар"), cat: 0, looks: [["month", L.t("Місяць"), 280, 280], ["day", L.t("День"), 180, 210], ["week", L.t("Тиждень"), 400, 120]] },
        { id: "year", name: L.t("Прогрес"), cat: 0, looks: [["bars", L.t("День, місяць, рік"), 300, 180], ["ring", L.t("Рік кільцем"), 180, 180, true], ["dots", L.t("Рік у крапках"), 400, 130]] },
        { id: "sun", name: L.t("Сонце"), cat: 0, looks: [["arc", L.t("Дуга"), 300, 180], ["line", L.t("Лінія"), 300, 100], ["pair", L.t("Схід і захід"), 240, 130]] },
        { id: "player", name: L.t("Плеєр"), cat: 1, looks: [["card", L.t("Картка"), 380, 150], ["vinyl", L.t("Платівка"), 230, 280], ["cover", L.t("Обкладинка"), 250, 250], ["strip", L.t("Смужка"), 340, 80]] },
        { id: "viz", name: L.t("Візуалізатор"), cat: 1, looks: [["bars", L.t("Смужки"), 420, 130], ["dots", L.t("Крапки"), 420, 130], ["ring", L.t("Коло"), 230, 230, true]] },
        { id: "lyrics", name: L.t("Текст пісні"), cat: 1, looks: [["lines", L.t("Рядки"), 380, 230], ["now", L.t("Поточний рядок"), 460, 120], ["cover", L.t("З обкладинкою"), 440, 170]] },
        { id: "cpu", name: L.t("Процесор"), cat: 2, looks: meters },
        { id: "gpu", name: L.t("Відеокарта"), cat: 2, looks: meters },
        { id: "ram", name: L.t("Пам’ять"), cat: 2, looks: meters },
        { id: "disk", name: L.t("Диск"), cat: 2, looks: meters },
        { id: "temp", name: L.t("Температура"), cat: 2, looks: meters },
        { id: "net", name: L.t("Мережа"), cat: 2, looks: [["bars", L.t("Стовпчики"), 320, 140], ["line", L.t("Графік"), 340, 150], ["arrows", L.t("Швидкість"), 260, 120]] },
        { id: "uptime", name: L.t("Час роботи"), cat: 2, looks: [["bar", L.t("Смужка"), 280, 150], ["ring", L.t("Кільце"), 180, 180, true], ["text", L.t("Рядок"), 260, 90]] },
        { id: "weather", name: L.t("Погода"), cat: 3, looks: [["now", L.t("Зараз"), 300, 150], ["hours", L.t("По годинах"), 420, 160], ["days", L.t("По днях"), 300, 230]] },
        { id: "wellbeing", name: L.t("Добробут"), cat: 3, looks: [["list", L.t("Список"), 360, 270], ["ring", L.t("Кільце"), 220, 220, true], ["columns", L.t("Стовпчики"), 340, 200]] },
        { id: "power", name: L.t("Живлення"), cat: 3, looks: [["row", L.t("Ряд"), 300, 110], ["grid", L.t("Квадрат"), 180, 180], ["column", L.t("Стовпчик"), 84, 290]] },
        { id: "agenda", name: L.t("Справи"), cat: 4, looks: [["list", L.t("Список"), 290, 230], ["next", L.t("Найближча"), 320, 110], ["ring", L.t("Виконано"), 180, 180, true]] },
        { id: "note", name: L.t("Нотатка"), cat: 4, looks: [["paper", L.t("Папірець"), 220, 220], ["glass", L.t("Картка"), 280, 140], ["line", L.t("Великий рядок"), 420, 100]] },
        { id: "user", name: L.t("Користувач"), cat: 4, looks: [["card", L.t("Картка"), 300, 110], ["hello", L.t("Привітання"), 360, 120], ["face", L.t("Портрет"), 170, 210]] },
        { id: "logo", name: "Driftline", cat: 4, looks: [["mark", L.t("Лого"), 180, 180, true], ["name", L.t("Назва"), 300, 90], ["both", L.t("Разом"), 260, 270]] }
    ]
    readonly property var meters: [["ring", L.t("Кільце"), 170, 170], ["wave", L.t("Вода"), 170, 170, true], ["graph", L.t("Графік"), 270, 130], ["bar", L.t("Смужка"), 270, 90]]
    // з чим можна взаємодіяти поза редактором
    readonly property var hot: ["player", "power", "agenda"]
    // чого на замку бути не може: кнопки живлення там уже є свої
    readonly property var deskOnly: ["power"]

    // другий рядок галереї: у «Системі» спершу вигляд (кільце, вода…), в інших розділах сам віджет
    function groups(cat, lock) {
        const all = types.filter(t => t.cat === cat && !(lock && deskOnly.indexOf(t.id) >= 0))
        const tile = (t, l) => ({ type: t.id, look: l[0], name: t.name, sub: l[1], w: l[2], h: l[3] })
        if (cat !== 2) return all.map(t => ({ name: t.name, list: t.looks.map(l => tile(t, l)) }))
        const out = meters.map(m => ({ name: m[1], list: [] })), rest = { name: L.t("Інше"), list: [] }
        for (const t of all) for (const l of t.looks) (out.find(g => g.name === l[1]) ?? rest).list.push(tile(t, l))
        return out.concat(rest)
    }
    function type(id) { return types.find(t => t.id === id) }
    function look(id, look) { const t = type(id); return t ? t.looks.find(l => l[0] === look) ?? t.looks[0] : ["", "?", 170, 110] }
    // старі записи не мали id, вигляду й розміру
    function norm(list) {
        const seen = {}
        return (list ?? []).filter(o => type(o.type)).map(o => {
            let id = String(o.id ?? o.type)
            while (seen[id]) id += "_"
            seen[id] = true
            return Object.assign({ k: 1 }, o, { id: id, look: look(o.type, o.look)[0] })
        })
    }
    function size(o) { const l = look(o.type, o.look); return [l[2] * (o.k ?? 1), l[3] * (o.k ?? 1)] }
    function hits(a, b, gap) {
        const p = size(a), q = size(b)
        return a.x < b.x + q[0] + gap && b.x < a.x + p[0] + gap && a.y < b.y + q[1] + gap && b.y < a.y + p[1] + gap
    }
    // перше вільне місце
    function spot(o, rest, w, h) {
        const me = size(o)
        for (let y = 80; y + me[1] <= h - 40; y += 20)
            for (let x = 40; x + me[0] <= w - 40; x += 20)
                if (!rest.some(r => hits({ type: o.type, look: o.look, k: o.k, x: x, y: y }, r, 20))) return { x: x, y: y }
        return { x: 80, y: 120 }
    }
    // розкласти рівними рядами, зберігаючи приблизний порядок
    function tidy(list, w, h) {
        const out = []
        let x = 40, y = 80, row = 0
        for (const o of list.slice().sort((a, b) => Math.round(a.y / 150) - Math.round(b.y / 150) || a.x - b.x)) {
            const s = size(o)
            if (x + s[0] > w - 40 && x > 40) { x = 40; y += row + 20; row = 0 }
            out.push(Object.assign({}, o, { x: Math.round(x), y: Math.round(Math.min(y, h - s[1] - 20)) }))
            x += s[0] + 20; row = Math.max(row, s[1])
        }
        return out
    }
}
