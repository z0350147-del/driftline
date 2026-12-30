pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// розмови зі ШІ. Запити робить scripts/ai.py, він же береже ключі; тут лише розмови й вибір моделі
Singleton {
    id: a
    readonly property var who: ({
        openai: { name: "OpenAI", hint: "sk-…", site: "https://platform.openai.com/api-keys" },
        claude: { name: "Claude", hint: "sk-ant-…", site: "https://platform.claude.com/settings/keys" },
        gemini: { name: "Gemini", hint: "AIza…", site: "https://aistudio.google.com/apikey" },
        ollama: { name: "Ollama", hint: "", site: "https://ollama.com/download" }
    })
    property var chats: []          // { id, title, msgs: [{ role, content, bad }] }, найновіша перша
    property real cur: 0
    property string by: ""          // хто відповідає
    property var picked: ({})       // хто -> модель
    property var known: ({})        // хто -> список моделей
    property var has: []            // для кого є ключ
    readonly property string model: picked[by] ?? ""
    readonly property bool ready: by !== "" && model !== "" && (by === "ollama" || has.indexOf(by) >= 0)
    readonly property var chat: chats.find(c => c.id === cur) ?? null

    property bool busy: false
    property real busyIn: 0         // у якій розмові відповідає
    property string live: ""        // відповідь, яка ще друкується
    property string pile: ""
    property int edge: 0            // скільки щаблів ще проступає на краю
    property bool over: false       // модель закінчила, лишилось додрукувати
    property bool sending: false    // щойно надіслали: репліка вистрибує
    property bool checking: false   // перевіряємо ключ або питаємо моделі
    property string fault: ""       // чому не вийшло з ключем
    signal answered()
    signal joined()                 // ключ підійшов

    function say(code, text) {
        const n = who[by]?.name ?? ""
        return ({ key: L.t("Ключ не підійшов. Перевір його або встав інший"), money: L.t("На рахунку закінчились гроші"), denied: L.t("Цей ключ не має доступу до такої моделі"),
            model: L.t("Такої моделі більше нема. Вибери іншу"), long: L.t("Розмова задовга. Почни нову"), limit: L.t("Забагато запитів або скінчився ліміт. Спробуй трохи згодом"),
            net: L.t("Немає зв’язку. Перевір інтернет"), noollama: L.t("Ollama не запущена. Увімкни її й спробуй ще раз"), slow: L.t("Відповіді довго немає. Спробуй ще раз"),
            lost: L.t("Зв’язок обірвався посеред відповіді"), cut: L.t("Відповідь завелика й обірвалась"), refusal: L.t("Модель відмовилась на це відповідати"),
            nomodels: L.t("Ollama працює, але моделей ще немає. Скачай якусь: ollama pull") })[code] ?? n + ": " + (text || L.t("щось пішло не так"))
    }

    // ── розмови ──
    function fresh() { if (chats[0] && chats[0].msgs.length === 0) { cur = chats[0].id; return } const id = Date.now(); chats = [{ id: id, title: "", msgs: [] }].concat(chats).slice(0, 60); cur = id }
    function drop(id) {
        if (busy && busyIn === id) stop()
        chats = chats.filter(c => c.id !== id); if (cur === id) cur = chats[0]?.id ?? 0; saver.restart()
    }
    function edit(id, f) { chats = chats.map(c => c.id === id ? Object.assign({}, c, { msgs: f(c.msgs) }) : c); saver.restart() }
    function send(text) {
        text = text.trim(); if (!text || busy || !ready) return false
        if (!chat) fresh()
        const id = cur; sending = true; Qt.callLater(() => sending = false)
        chats = chats.map(c => c.id === id ? Object.assign({}, c, { title: c.title || text.split("\n")[0].slice(0, 60), msgs: c.msgs.concat({ role: "user", content: text }) }) : c)
        // розмова, у якій щойно писали, стає першою
        chats = [chat].concat(chats.filter(c => c.id !== id)); saver.restart(); start(id); return true
    }
    function again() { if (busy || !ready || !chat) return; edit(cur, m => m.filter((x, i) => !(i === m.length - 1 && x.role === "assistant"))); start(cur) }
    function start(id) {
        live = pile = ""; edge = 0; over = false; busyIn = id; busy = true; talk.ended = false
        // порожні й невдалі відповіді не посилаємо; двоє «user» поспіль зливаємо
        const l = []
        for (const m of chats.find(c => c.id === id).msgs) {
            if (!m.content) continue
            if (l.length && l[l.length - 1].role === m.role) l[l.length - 1].content += "\n\n" + m.content
            else l.push({ role: m.role, content: m.content })
        }
        talk.query = JSON.stringify({ who: by, model: model, talk: l }); talk.running = true
    }
    function finish(bad) {
        if (!busy) return
        flow.stop(); live += pile; pile = ""; over = false; edge = 0; busy = false; talk.ended = true
        const m = { role: "assistant", content: live.trim() }; if (bad) m.bad = bad
        if (m.content || bad) edit(busyIn, l => l.concat(m))
        live = ""; answered()
    }
    function stop() { if (!busy) return; const had = live + pile; finish(had.trim() ? "" : L.t("Зупинено")); talk.running = false }

    Process {
        id: talk
        property string query
        property bool ended: true
        command: ["python3", Quickshell.shellPath("scripts/ai.py"), "chat"]; stdinEnabled: true
        onStarted: { write(query + "\n"); query = "" }
        stdout: SplitParser { onRead: line => {
            if (talk.ended) return
            let d; try { d = JSON.parse(line) } catch (e) { return }
            if (d.t) { a.pile += d.t; if (!flow.running) flow.start() }
            else if (d.done) { talk.ended = true; a.over = true; if (!flow.running) flow.start() }
            else if (d.error) a.finish(a.say(d.error, d.text))
        } }
        onExited: if (!ended) a.finish(a.say("lost"))
    }
    // модель шле шматками, а друкуємо рівно: що більше назбиралось, то швидше. Довгу відповідь оновлюємо рідше, бо її щоразу верстати наново
    Timer {
        id: flow
        interval: a.live.length > 12000 ? 160 : a.live.length > 4000 ? 80 : 33; repeat: true
        onTriggered: {
            if (a.pile) {
                let n = Math.max(2, Math.ceil(a.pile.length * interval / (a.over ? 260 : 420)))
                const c = a.pile.charCodeAt(n - 1); if (c >= 0xD800 && c < 0xDC00) n++      // емодзі не ріжемо навпіл
                a.live += a.pile.slice(0, n); a.pile = a.pile.slice(n); a.edge = 6
            }
            else if (a.edge > 0) a.edge--
            else if (a.over) a.finish("")
            else stop()
        }
    }

    // ── ключі й моделі ──
    property string trying: ""
    function ask(what, whom, key) {
        if (checking) return
        fault = ""; trying = whom; checking = true; admin.what = what
        admin.query = JSON.stringify(what === "key" ? { who: whom, key: key } : { who: whom })
        admin.command = ["python3", Quickshell.shellPath("scripts/ai.py"), what]; admin.running = true
    }
    function forget(whom) { if (busy) stop(); ask("forget", whom); if (by === whom) by = "" }
    function choose(m) { picked = Object.assign({}, picked, { [by]: m }); saver.restart() }
    function use(whom) { by = whom; fault = ""; saver.restart() }
    Process {
        id: admin
        property string query
        property string what
        stdinEnabled: true
        onStarted: { write(query + "\n"); query = "" }
        stdout: StdioCollector { onStreamFinished: {
            a.checking = false
            let d = {}; try { d = JSON.parse(text) } catch (e) { d = { error: "bad" } }
            if (admin.what === "forget") { a.has = a.has.filter(x => x !== a.trying); a.saveNow(); return }
            if (d.error) { a.fault = a.say(d.error, d.text); return }
            if (!d.models.length) { a.fault = a.trying === "ollama" ? a.say("nomodels") : a.say("denied"); return }
            a.known = Object.assign({}, a.known, { [a.trying]: d.models })
            if (d.saved && a.has.indexOf(a.trying) < 0) a.has = a.has.concat(a.trying)
            if (d.models.indexOf(a.picked[a.trying]) < 0) a.picked = Object.assign({}, a.picked, { [a.trying]: d.best })
            const first = admin.what === "key" || a.by !== a.trying; a.use(a.trying); if (first) a.joined()
        } }
    }
    Process { running: true; command: ["python3", Quickshell.shellPath("scripts/ai.py"), "has"]; stdout: StdioCollector { onStreamFinished: try { a.has = JSON.parse(text).has } catch (e) {} } }

    // ── пам'ять ──
    function saveNow() { saver.stop(); store.setText(JSON.stringify({ by: by, picked: picked, chats: chats.filter(c => c.msgs.length) })) }
    Timer { id: saver; interval: 400; onTriggered: a.saveNow() }
    FileView { id: store; path: Quickshell.statePath("ai.json"); blockLoading: true; printErrors: false }
    Component.onCompleted: {
        try { const d = JSON.parse(store.text()); if (Array.isArray(d.chats)) chats = d.chats; by = d.by ?? ""; picked = d.picked ?? {} } catch (e) {}
        cur = chats[0]?.id ?? 0
    }
}
