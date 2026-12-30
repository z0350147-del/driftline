pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// емодзі: порядок як у Unicode, назви й ключові слова різними мовами з CLDR (тека emoji)
Singleton {
    id: e
    property bool on: false             // дані читаємо, лише коли вперше знадобились
    // шрифт як на айфоні, якщо він стоїть у системі; інакше звичайний
    readonly property bool apple: Qt.fontFamilies().indexOf("Apple Color Emoji") >= 0
    readonly property string family: apple ? "Apple Color Emoji" : "Noto Color Emoji"
    readonly property var cats: [["clock", L.t("Часто вживані")], ["😀", L.t("Усмішки")], ["👋", L.t("Люди")], ["🐻", L.t("Тварини й природа")], ["🍔", L.t("Їжа й напої")], ["⚽", L.t("Дозвілля")], ["🚗", L.t("Подорожі")], ["💡", L.t("Речі")], ["❤️", L.t("Символи")], ["🏁", L.t("Прапори")]]

    FileView { id: list; path: e.on ? Quickshell.shellPath("assets/emoji/list.txt") : ""; blockLoading: true; printErrors: false }
    readonly property var groups: on ? list.text().trim().split("\n").map(l => l.split(" ")) : []
    // колір шкіри: 0 жовтий, 1–5 від світлого до темного; «+» позначає ті, що його мають
    property int tone: 0
    function dress(c) {
        if (!c.endsWith("+")) return c
        c = c.slice(0, -1)
        if (!tone) return c
        const a = Array.from(c)
        return a[0] + String.fromCodePoint(0x1F3FA + tone) + a.slice(a[1] === "\uFE0F" ? 2 : 1).join("")
    }
    function bare(c) { return c.replace(/\+$/, "") }
    readonly property var toned: { const m = {}; for (const g of groups) for (const c of g) if (c.endsWith("+")) m[bare(c)] = true; return m }

    // ── часті ──
    property var uses: ({})             // емодзі -> [скільки, коли востаннє]
    FileView { id: store; path: Quickshell.statePath("emoji.json"); blockLoading: true; printErrors: false
        onLoaded: try { const d = JSON.parse(text()); e.uses = d.uses ?? {}; e.tone = d.tone ?? 0 } catch (x) {} }
    function keep() { store.setText(JSON.stringify({ uses: uses, tone: tone })) }
    onToneChanged: keep()
    readonly property var often: Object.keys(uses).sort((a, b) => uses[b][0] - uses[a][0] || uses[b][1] - uses[a][1]).slice(0, 48)
    function used(c) { const u = Object.assign({}, uses); u[c] = [(u[c]?.[0] ?? 0) + 1, Date.now()]; uses = u; keep() }

    // ── пошук: своєю мовою й англійською, а кирилицею ще й українською та російською ──
    property var books: ({})
    Component { id: reader; FileView { blockLoading: true; printErrors: false } }
    function book(lang) {
        if (books[lang]) return books[lang]
        const f = reader.createObject(e, { path: Quickshell.shellPath("assets/emoji/" + lang + ".txt") }), m = []
        for (const l of f.text().split("\n")) { const p = l.split("\t"); if (p.length > 2) m.push([p[0], p[1], p[1].toLowerCase(), p[2]]) }
        f.destroy(); books[lang] = m
        return m
    }
    function name(c) { return on ? book(L.lang).find(r => r[0] === c)?.[1] ?? "" : "" }
    function find(q, most) {
        q = q.toLowerCase().trim()
        if (!q) return []
        const langs = [L.lang, "en"].concat(/[а-яіїєґ]/.test(q) ? ["uk", "ru"] : []).filter((x, i, a) => a.indexOf(x) === i), best = {}
        langs.forEach(lang => { for (const r of book(lang)) {
            const k = r[2] === q ? 6 : r[2].startsWith(q) ? 5 : (" " + r[3] + " ").includes(" " + q + " ") ? 4 : (" " + r[2]).includes(" " + q) ? 3 : (" " + r[3]).includes(" " + q) ? 2 : 0
            if (k > (best[r[0]] ?? 0)) best[r[0]] = k
        } })
        // за однакової влучності лишається звичний порядок
        return Object.keys(best).map((c, i) => [c, best[c], i]).sort((a, b) => b[1] - a[1] || a[2] - b[2]).slice(0, most ?? 160).map(x => toned[x[0]] ? x[0] + "+" : x[0])
    }
}
