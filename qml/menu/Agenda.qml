import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// справи календаря та нагадування; лежать поза проєктом, у теці стану
Scope {
    id: a
    property var own: []        // { id, day: "2026-12-29", time: "14:30" або "", text, done, told }
    property var far: []        // з Google чи CalDAV: { uid, acc, day, time, text, first, mine }
    property var marks: ({})    // що зроблено з подіями здалеку: id -> { done, told }
    readonly property var items: own.concat(far.map(e => {
        const id = "r|" + e.acc + "|" + e.uid + "|" + e.day + "|" + e.time, m = marks[id] ?? {}
        return { id: id, day: e.day, time: e.time, text: e.text || L.t("Без назви"), done: !!m.done, told: !!m.told, far: true, mine: !!e.mine, uid: e.uid, acc: e.acc }
    }))
    signal due(string text, string time)

    FileView {
        id: store; path: Quickshell.statePath("agenda.json"); blockLoading: true; printErrors: false
        onLoaded: try { const l = JSON.parse(text()); if (Array.isArray(l)) a.own = l } catch (e) {}
    }
    function put(l) { own = l; store.setText(JSON.stringify(l)) }
    function mark(ids, what) {
        const m = Object.assign({}, marks), old = key(new Date(Date.now() - 40 * 86400000))
        // позначки давніх подій більше не потрібні
        for (const k in m) if (k.split("|").slice(-2)[0] < old) delete m[k]
        for (const id of ids) m[id] = Object.assign({}, m[id], what)
        marks = m; cache.setText(JSON.stringify({ accounts: accounts, items: far, marks: m }))
    }

    // ── Google та CalDAV: усю роботу робить cal.py, паролі лежать лише в його файлі ──
    property var accounts: []           // { id, kind, name, write }
    property var bad: ({})              // акаунт -> чому не оновився
    property string error: ""
    property real fresh: 0              // коли оновлено, мс
    readonly property bool busy: worker.running
    readonly property bool shared: accounts.some(x => x.write)
    signal joined()
    FileView {
        id: cache; path: Quickshell.statePath("calendar-cache.json"); blockLoading: true; printErrors: false
        onLoaded: try { const d = JSON.parse(text()); a.marks = d.marks ?? {}; a.accounts = d.accounts ?? []; a.far = d.items ?? [] } catch (e) {}
    }
    property var queue: []
    function ask(job, local) { queue = queue.concat({ job: job, local: local ?? 0 }); pump() }
    function pump() { if (worker.running || !queue.length) return; worker.now = queue[0]; queue = queue.slice(1); worker.running = true }
    function sync() { if (accounts.length && !worker.running && !queue.length) ask({ do: "sync" }) }
    function connect(kind, url, user, pass) { error = ""; ask({ do: "add", kind: kind, url: url, user: user, pass: pass }) }
    function leave(id) { error = ""; ask({ do: "drop", id: id }) }
    Process {
        id: worker
        property var now: null
        command: ["python3", Quickshell.shellPath("scripts/cal.py"), Quickshell.statePath("calendar.json")]
        stdinEnabled: true
        onStarted: { write(JSON.stringify(now.job)); stdinEnabled = false }
        stdout: StdioCollector { onStreamFinished: a.answer(text, worker.now) }
        onExited: { stdinEnabled = true; now = null; Qt.callLater(a.pump) }
    }
    function answer(text, now) {
        let d = null
        try { d = JSON.parse(text) } catch (e) {}
        if (!d?.ok) { error = d?.error ?? "bad"; return }
        // акаунт, що не відповів, тримає попередні події
        far = d.items.concat(far.filter(e => d.bad[e.acc] !== undefined && d.accounts.some(x => x.id === e.acc)))
        accounts = d.accounts; bad = d.bad; fresh = Date.now()
        mark([], {})
        // справа вже на сервері: місцева копія зайва
        if (now?.local && far.some(e => e.mine && e.day === now.job.day && e.text === now.job.text)) put(own.filter(i => i.id !== now.local))
        if (now?.job.do === "add") joined()
    }
    Timer { interval: 900000; running: a.accounts.length > 0; repeat: true; onTriggered: a.sync() }
    Timer { interval: 8000; running: true; onTriggered: a.sync() }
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
        const id = Math.max(Date.now(), ...own.map(i => i.id + 1))
        put(own.concat({ id: id, day: key(d), time: time, text: text, done: false, told: past }))
        if (shared) ask({ do: "put", day: key(d), time: time, text: text }, id)
    }
    function toggle(id) {
        const i = items.find(x => x.id === id)
        if (i?.far) { mark([id], { done: !i.done }); return }
        put(own.map(i => i.id === id ? Object.assign({}, i, { done: !i.done }) : i))
    }
    // чужі події не чіпаємо: прибрати можна лише створені тут
    function mayRemove(i) { return !i.far || i.mine }
    function remove(id) {
        const i = items.find(x => x.id === id)
        if (!i?.far) { put(own.filter(x => x.id !== id)); return }
        if (!i.mine) return
        far = far.filter(e => e.uid !== i.uid); ask({ do: "del", uid: i.uid, acc: i.acc })
    }

    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const now = new Date()
            const today = a.key(now)
            // події здалеку, що вже минули, не згадуємо: лише свіжі, до 10 хвилин
            const hot = a.items.filter(i => i.time && !i.told && !i.done && i.day <= today && (!i.far || i.day === today) && new Date(i.day + "T" + i.time) <= now && (!i.far || now - new Date(i.day + "T" + i.time) < 600000))
            if (!hot.length) return
            if (hot.some(i => i.far)) a.mark(hot.filter(i => i.far).map(i => i.id), { told: true })
            if (hot.some(i => !i.far)) a.put(a.own.map(i => hot.indexOf(i) >= 0 ? Object.assign({}, i, { told: true }) : i))
            for (const i of hot) {
                const late = now - new Date(i.day + "T" + i.time) > 300000
                a.due(i.text, i.time)
                Quickshell.execDetached(["notify-send", "-a", L.t("Календар"), "-u", "critical", "--", (late ? L.t("Пропущено, ") : "") + i.time, i.text])
            }
        }
    }
}
