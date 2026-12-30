import Quickshell
import Quickshell.Io
import QtQuick

// справи календаря та нагадування; лежать поза проєктом, у теці стану
Scope {
    id: a
    property var items: []      // { id, day: "2026-12-29", time: "14:30" або "", text, done, told }
    signal due(string text, string time)

    FileView {
        id: store; path: Quickshell.statePath("agenda.json"); blockLoading: true; printErrors: false
        onLoaded: try { const l = JSON.parse(text()); if (Array.isArray(l)) a.items = l } catch (e) {}
    }
    function put(l) { items = l; store.setText(JSON.stringify(l)) }
    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd") }
    function on(d) {
        const k = key(d)
        return items.filter(i => i.day === k).sort((x, y) => (x.time || "99").localeCompare(y.time || "99"))
    }
    // «14:30 лікар» або «9.00 дзвінок»: час на початку вмикає нагадування
    function add(d, line) {
        const m = line.trim().match(/^([01]?\d|2[0-3])[:.]([0-5]\d)\s+(.+)$/)
        const text = m ? m[3] : line.trim()
        if (!text) return
        const time = m ? m[1].padStart(2, "0") + ":" + m[2] : ""
        const past = !!time && new Date(key(d) + "T" + time) <= new Date()
        put(items.concat({ id: Math.max(Date.now(), ...items.map(i => i.id + 1)), day: key(d), time: time, text: text, done: false, told: past }))
    }
    function toggle(id) { put(items.map(i => i.id === id ? Object.assign({}, i, { done: !i.done }) : i)) }
    function remove(id) { put(items.filter(i => i.id !== id)) }

    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const now = new Date()
            const hot = a.items.filter(i => i.time && !i.told && !i.done && new Date(i.day + "T" + i.time) <= now)
            if (!hot.length) return
            a.put(a.items.map(i => hot.indexOf(i) >= 0 ? Object.assign({}, i, { told: true }) : i))
            for (const i of hot) {
                const late = now - new Date(i.day + "T" + i.time) > 300000
                a.due(i.text, i.time)
                Quickshell.execDetached(["notify-send", "-a", L.t("Календар"), "-u", "critical", "--", (late ? L.t("Пропущено, ") : "") + i.time, i.text])
            }
        }
    }
}
