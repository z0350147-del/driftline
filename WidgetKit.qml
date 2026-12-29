pragma Singleton
import Quickshell
import QtQuick

// каталог віджетів. Вигляд: [код, назва, ширина, висота, круглий]
Singleton {
    readonly property var cats: ["Час", "Медіа", "Система", "Інфо", "Особисте"]
    readonly property var types: [
        { id: "clock", name: "Годинник", cat: 0, looks: [["digits", "Цифри", 340, 180], ["stack", "Стовпчик", 200, 270], ["flip", "Табло", 340, 160], ["words", "Словами", 330, 160], ["ring", "Секунди", 220, 220, true]] },
        { id: "analog", name: "Стрілки", cat: 0, looks: [["classic", "Класика", 220, 220, true], ["arcs", "Дуги", 220, 220, true], ["numbers", "З цифрами", 220, 220, true]] },
        { id: "calendar", name: "Календар", cat: 0, looks: [["month", "Місяць", 280, 280], ["day", "День", 180, 210], ["week", "Тиждень", 400, 120]] },
        { id: "year", name: "Прогрес", cat: 0, looks: [["bars", "День, місяць, рік", 300, 180], ["ring", "Рік кільцем", 180, 180, true], ["dots", "Рік у крапках", 400, 130]] },
        { id: "sun", name: "Сонце", cat: 0, looks: [["arc", "Дуга", 300, 180], ["line", "Лінія", 300, 100], ["pair", "Схід і захід", 240, 130]] },
        { id: "player", name: "Плеєр", cat: 1, looks: [["card", "Картка", 380, 150], ["vinyl", "Платівка", 230, 280], ["cover", "Обкладинка", 250, 250], ["strip", "Смужка", 340, 80]] },
        { id: "viz", name: "Візуалізатор", cat: 1, looks: [["bars", "Смужки", 420, 130], ["dots", "Крапки", 420, 130], ["ring", "Коло", 230, 230, true]] },
        { id: "lyrics", name: "Текст пісні", cat: 1, looks: [["lines", "Рядки", 380, 230], ["now", "Поточний рядок", 460, 120], ["cover", "З обкладинкою", 440, 170]] },
        { id: "cpu", name: "Процесор", cat: 2, looks: meters },
        { id: "gpu", name: "Відеокарта", cat: 2, looks: meters },
        { id: "ram", name: "Пам’ять", cat: 2, looks: meters },
        { id: "disk", name: "Диск", cat: 2, looks: meters },
        { id: "temp", name: "Температура", cat: 2, looks: meters },
        { id: "net", name: "Мережа", cat: 2, looks: [["bars", "Стовпчики", 320, 140], ["line", "Графік", 340, 150], ["arrows", "Швидкість", 260, 120]] },
        { id: "uptime", name: "Час роботи", cat: 2, looks: [["bar", "Смужка", 280, 150], ["ring", "Кільце", 180, 180, true], ["text", "Рядок", 260, 90]] },
        { id: "weather", name: "Погода", cat: 3, looks: [["now", "Зараз", 300, 150], ["hours", "По годинах", 420, 160], ["days", "По днях", 300, 230]] },
        { id: "wellbeing", name: "Добробут", cat: 3, looks: [["list", "Список", 360, 270], ["ring", "Кільце", 220, 220, true], ["columns", "Стовпчики", 340, 200]] },
        { id: "power", name: "Живлення", cat: 3, looks: [["row", "Ряд", 300, 110], ["grid", "Квадрат", 180, 180], ["column", "Стовпчик", 84, 290]] },
        { id: "agenda", name: "Справи", cat: 4, looks: [["list", "Список", 290, 230], ["next", "Найближча", 320, 110], ["ring", "Виконано", 180, 180, true]] },
        { id: "note", name: "Нотатка", cat: 4, looks: [["paper", "Папірець", 220, 220], ["glass", "Картка", 280, 140], ["line", "Великий рядок", 420, 100]] },
        { id: "user", name: "Користувач", cat: 4, looks: [["card", "Картка", 300, 110], ["hello", "Привітання", 360, 120], ["face", "Портрет", 170, 210]] },
        { id: "logo", name: "Driftline", cat: 4, looks: [["mark", "Лого", 180, 180, true], ["name", "Назва", 300, 90], ["both", "Разом", 260, 270]] }
    ]
    readonly property var meters: [["ring", "Кільце", 170, 170], ["wave", "Вода", 170, 170, true], ["graph", "Графік", 270, 130], ["bar", "Смужка", 270, 90]]
    // з чим можна взаємодіяти поза редактором
    readonly property var hot: ["player", "power", "agenda"]
    // чого на замку бути не може: кнопки живлення там уже є свої
    readonly property var deskOnly: ["power"]

    // другий рядок галереї: у «Системі» спершу вигляд (кільце, вода…), в інших розділах сам віджет
    function groups(cat, lock) {
        const all = types.filter(t => t.cat === cat && !(lock && deskOnly.indexOf(t.id) >= 0))
        const tile = (t, l) => ({ type: t.id, look: l[0], name: t.name, sub: l[1], w: l[2], h: l[3] })
        if (cat !== 2) return all.map(t => ({ name: t.name, list: t.looks.map(l => tile(t, l)) }))
        const out = meters.map(m => ({ name: m[1], list: [] })), rest = { name: "Інше", list: [] }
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
