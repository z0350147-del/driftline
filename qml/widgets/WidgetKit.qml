pragma Singleton
import Quickshell
import QtQuick
import qs.qml.core

// каталог віджетів. Вигляд: [код, назва, ширина, висота, круглий, малює себе без картки]
Singleton {
    readonly property var cats: [L.t("Час"), L.t("Медіа"), L.t("Система"), L.t("Корисне"), L.t("Особисте"), L.t("Табло"), L.t("Фігури")]
    readonly property var types: [
        { id: "clock", name: L.t("Годинник"), cat: 0, looks: [["poster", L.t("Великий день"), 1000, 270], ["big", L.t("Великий час"), 1000, 380], ["left", L.t("Зліва"), 760, 330], ["chip", L.t("Плашка"), 280, 88], ["digits", L.t("Цифри"), 340, 180], ["stack", L.t("Стовпчик"), 200, 270], ["flip", L.t("Перекидне табло"), 340, 160], ["words", L.t("Словами"), 330, 160], ["ring", L.t("Секунди"), 220, 220, true]] },
        { id: "analog", name: L.t("Стрілки"), cat: 0, looks: [["classic", L.t("Класика"), 220, 220, true], ["arcs", L.t("Дуги"), 220, 220, true], ["numbers", L.t("З цифрами"), 220, 220, true]] },
        { id: "calendar", name: L.t("Календар"), cat: 0, looks: [["month", L.t("Місяць"), 280, 280], ["day", L.t("День"), 180, 210], ["week", L.t("Тиждень"), 400, 120]] },
        { id: "year", name: L.t("Скільки минуло"), cat: 0, looks: [["bars", L.t("День, місяць, рік"), 300, 180], ["ring", L.t("Рік кільцем"), 180, 180, true], ["dots", L.t("Рік у крапках"), 400, 130]] },
        { id: "sun", name: L.t("Сонце"), cat: 0, looks: [["arc", L.t("Дуга"), 300, 180], ["line", L.t("Лінія"), 300, 100], ["pair", L.t("Схід і захід"), 240, 130]] },
        { id: "moon", name: L.t("Місяць у небі"), cat: 0, looks: [["disc", L.t("Диск"), 180, 180, true], ["chip", L.t("Плашка"), 280, 88], ["card", L.t("Картка"), 320, 140], ["week", L.t("Тиждень"), 400, 120]] },
        { id: "time", name: L.t("Незвичні годинники"), cat: 0, looks: [["orbit", L.t("Орбіти"), 240, 240, true], ["scale", L.t("Шкала дня"), 424, 116], ["binary", L.t("Двійковий"), 210, 190]] },
        { id: "until", name: L.t("Скільки лишилось"), cat: 0, looks: [["days", L.t("Дні"), 220, 200], ["chip", L.t("Плашка"), 280, 88], ["ring", L.t("Кільце"), 180, 180, true], ["bar", L.t("Смужка"), 340, 110]] },
        { id: "world", name: L.t("Світовий час"), cat: 0, looks: [["list", L.t("Список"), 300, 220], ["row", L.t("Циферблати"), 460, 140]] },
        { id: "player", name: L.t("Плеєр"), cat: 1, looks: [["card", L.t("Картка"), 380, 150], ["wide", L.t("Широкий"), 640, 172], ["vinyl", L.t("Платівка"), 230, 280], ["cover", L.t("Обкладинка"), 250, 250], ["strip", L.t("Смужка"), 340, 80], ["block", L.t("Блок"), 420, 180, false, true]] },
        { id: "viz", name: L.t("Візуалізатор"), cat: 1, looks: [["bars", L.t("Смужки"), 420, 130], ["wave", L.t("Хвиля"), 1200, 160], ["dots", L.t("Крапки"), 420, 130], ["ring", L.t("Коло"), 230, 230, true]] },
        { id: "lyrics", name: L.t("Текст пісні"), cat: 1, looks: [["lines", L.t("Рядки"), 380, 230], ["now", L.t("Поточний рядок"), 460, 120], ["cover", L.t("З обкладинкою"), 440, 170]] },
        { id: "volume", name: L.t("Гучність"), cat: 1, looks: [["pill", L.t("Стовпчик"), 90, 240], ["ring", L.t("Кільце"), 180, 180, true], ["bar", L.t("Смужка"), 320, 90]] },
        { id: "cpu", name: L.t("Процесор"), cat: 2, looks: meters },
        { id: "gpu", name: L.t("Відеокарта"), cat: 2, looks: meters },
        { id: "ram", name: L.t("Пам’ять"), cat: 2, looks: meters },
        { id: "mem", name: L.t("Оперативка докладно"), cat: 2, looks: [["apps", L.t("Хто їсть пам’ять"), 340, 246], ["mosaic", L.t("Мозаїка"), 345, 225], ["stick", L.t("Планка"), 420, 152], ["layers", L.t("З чого складається"), 340, 222]] },
        { id: "disk", name: L.t("Диск"), cat: 2, looks: meters },
        { id: "temp", name: L.t("Температура"), cat: 2, looks: meters },
        { id: "net", name: L.t("Мережа"), cat: 2, looks: [["bars", L.t("Стовпчики"), 320, 140], ["line", L.t("Графік"), 340, 150], ["arrows", L.t("Швидкість"), 260, 120]] },
        { id: "uptime", name: L.t("Час роботи"), cat: 2, looks: [["bar", L.t("Смужка"), 280, 150], ["ring", L.t("Кільце"), 180, 180, true], ["text", L.t("Рядок"), 260, 90]] },
        { id: "system", name: L.t("Уся система"), cat: 2, looks: [["rings", L.t("Кільця"), 230, 230, true], ["bars", L.t("Смужки"), 320, 206], ["text", L.t("Термінал"), 320, 208]] },
        { id: "battery", name: L.t("Заряд пристроїв"), cat: 2, looks: [["list", L.t("Список"), 300, 180], ["ring", L.t("Кільце"), 170, 170, true]] },
        { id: "spaces", name: L.t("Робочі столи"), cat: 2, looks: [["dots", L.t("Крапки"), 320, 60], ["grid", L.t("Плитка"), 240, 160], ["big", L.t("Номер"), 150, 150]] },
        { id: "console", name: L.t("Консоль"), cat: 2, looks: [["term", L.t("Термінал"), 380, 240], ["wide", L.t("Широкий"), 640, 220], ["status", L.t("Статус"), 300, 190]] },
        { id: "weather", name: L.t("Погода"), cat: 3, looks: [["now", L.t("Зараз"), 300, 150], ["big", L.t("Велика"), 700, 260], ["chip", L.t("Плашка"), 280, 88], ["hours", L.t("По годинах"), 420, 160], ["days", L.t("По днях"), 300, 230]] },
        { id: "wellbeing", name: L.t("Час за комп’ютером"), cat: 3, looks: [["list", L.t("Список"), 360, 270], ["ring", L.t("Кільце"), 220, 220, true], ["columns", L.t("Стовпчики"), 340, 200]] },
        { id: "power", name: L.t("Вимкнення і сон"), cat: 3, looks: [["row", L.t("Ряд"), 300, 110], ["grid", L.t("Квадрат"), 180, 180], ["column", L.t("Стовпчик"), 84, 290]] },
        { id: "forecast", name: L.t("Прогноз погоди"), cat: 3, looks: [["curve", L.t("Крива"), 400, 170], ["rain", L.t("Дощ"), 340, 150]] },
        { id: "notifs", name: L.t("Сповіщення"), cat: 3, looks: [["list", L.t("Список"), 360, 246], ["count", L.t("Кількість"), 170, 170, true]] },
        { id: "toggles", name: L.t("Перемикачі"), cat: 3, looks: [["row", L.t("Ряд"), 350, 74], ["grid", L.t("Плитка"), 200, 140]] },
        { id: "apps", name: L.t("Програми"), cat: 3, looks: [["row", L.t("Ряд"), 372, 80], ["grid", L.t("Плитка"), 210, 210]] },
        { id: "agenda", name: L.t("Справи"), cat: 4, looks: [["list", L.t("Список"), 290, 230], ["next", L.t("Найближча"), 320, 110], ["ring", L.t("Виконано"), 180, 180, true]] },
        { id: "note", name: L.t("Нотатка"), cat: 4, looks: [["paper", L.t("Папірець"), 220, 220], ["glass", L.t("Картка"), 280, 140], ["line", L.t("Великий рядок"), 420, 100]] },
        { id: "user", name: L.t("Користувач"), cat: 4, looks: [["card", L.t("Картка"), 300, 110], ["hello", L.t("Привітання"), 360, 120], ["face", L.t("Фото профілю"), 170, 210]] },
        { id: "logo", name: "Driftline", cat: 4, looks: [["mark", L.t("Лого"), 180, 180, true], ["name", L.t("Назва"), 300, 90], ["both", L.t("Разом"), 260, 270]] },
        { id: "focus", name: L.t("Таймер для роботи"), cat: 4, looks: [["ring", L.t("Кільце"), 200, 200, true], ["card", L.t("Картка"), 320, 120]] },
        { id: "water", name: L.t("Вода за день"), cat: 4, looks: [["glass", L.t("Склянка"), 170, 220], ["drops", L.t("Краплі"), 340, 106]] },
        { id: "photo", name: L.t("Фото"), cat: 4, looks: [["frame", L.t("Рамка"), 320, 220], ["polaroid", L.t("Полароїд"), 220, 260], ["circle", L.t("Коло"), 200, 200, true]] },
        { id: "board", name: L.t("Табло"), cat: 5, looks: [["time", L.t("Час"), 408, 196, false, true], ["date", L.t("Число"), 196, 196, false, true], ["ram", L.t("Пам’ять"), 196, 196, false, true], ["load", L.t("Навантаження"), 408, 196, false, true], ["music", L.t("Музика"), 408, 196, false, true], ["weather", L.t("Погода"), 196, 196, false, true]] },
        { id: "shape", name: L.t("Фігури"), cat: 6, looks: [["clock", L.t("Час"), 240, 240, true, true], ["date", L.t("Число"), 220, 220, true, true], ["ram", L.t("Пам’ять"), 230, 230, true, true], ["load", L.t("Навантаження"), 420, 160, false, true], ["weather", L.t("Погода"), 340, 170, false, true]] }
    ]
    readonly property var meters: [["ring", L.t("Кільце"), 170, 170], ["chip", L.t("Плашка"), 280, 88], ["wave", L.t("Вода"), 170, 170, true], ["graph", L.t("Графік"), 270, 130], ["bar", L.t("Смужка"), 270, 90]]
    // з чим можна взаємодіяти поза редактором
    readonly property var hot: ["player", "power", "agenda", "focus", "volume", "toggles", "spaces", "water", "photo", "apps", "console"]
    // чого на замку бути не може: там кнопки не діють, а сповіщення й вивід скриптів бачив би будь-хто
    readonly property var deskOnly: ["power", "toggles", "spaces", "apps", "notifs", "console"]
    // готові скрипти «Консолі»: [кнопка, скрипт]. Перший рядок «# …» стає заголовком віджета,
    // а рядки «назва: значення» вигляд «Статус» позначає кольором
    readonly property var scripts: [
        // та сама перевірка їде на сервер через bash -s; $2 віднімає власне з'єднання віджета
        ["SSH", "# SSH\nhost=\"\"   # " + L.t("порожньо: цей комп'ютер") + "\nport=22\nuser=$USER\n\ncheck() {\n  s=ssh; systemctl cat sshd >/dev/null 2>&1 && s=sshd\n  echo \"$s: $(systemctl is-active $s)\"\n  echo \"" + L.t("порт") + " $1: $(ss -Hltn \"sport = :$1\" | grep -q . && echo open || echo closed)\"\n  echo \"" + L.t("підключень") + ": $(( $(ss -Htn state established \"sport = :$1\" | wc -l) - $2 ))\"\n}\n\nif [ -z \"$host\" ]; then check \"$port\" 0; exit; fi\nssh -o BatchMode=yes -o ConnectTimeout=5 -p \"$port\" \"$user@$host\" bash -s <<< \"$(declare -f check); check $port 1\" || echo \"$host: offline\""],
        [L.t("Сервер"), "# " + L.t("Сервер") + "\nh=user@example.com\nif r=$(ssh -o BatchMode=yes -o ConnectTimeout=5 \"$h\" uptime -p 2>&1); then\n  echo \"$h: online\"\nelse\n  echo \"$h: offline\"\nfi\necho \"$r\""],
        [L.t("Служби"), "# " + L.t("Служби") + "\nfor s in sshd NetworkManager bluetooth docker; do\n  echo \"$s: $(systemctl is-active $s)\"\ndone"],
        [L.t("Порти"), "# " + L.t("Порти") + "\nss -Hltn | awk '{print $4}' | sort -u | head -n 10"]
    ]
    // віджети зі своїм текстом: підказка для поля в редакторі
    readonly property var words: ({ note: L.t("Текст нотатки"), until: L.t("31.12 Новий рік"), photo: L.t("/шлях/до/картинки, порожньо: шпалери") })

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
        // на всю ширину (хвиля): лишається на місці, рядами її не розкласти
        const wide = list.filter(o => size(o)[0] > w - 80), rest = list.filter(o => size(o)[0] <= w - 80)
        for (const o of rest.sort((a, b) => Math.round(a.y / 150) - Math.round(b.y / 150) || a.x - b.x)) {
            const s = size(o)
            if (x + s[0] > w - 40 && x > 40) { x = 40; y += row + 20; row = 0 }
            out.push(Object.assign({}, o, { x: Math.round(x), y: Math.round(Math.min(y, h - s[1] - 20)) }))
            x += s[0] + 20; row = Math.max(row, s[1])
        }
        return out.concat(wide)
    }
}
