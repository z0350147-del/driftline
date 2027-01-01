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
    // з налаштувань: ніколи не питати; і навіть про те, чого не повернути
    property bool free4: false
    property bool risky: false
    property bool narrate: true
    property string tone: "Kore"
    property string spoken: ""       // говоримо голосом (мова панелі): відповідь коротка, бо її читають уголос
    property bool sending: false    // щойно надіслали: репліка вистрибує
    property var pending: []        // розмови з наступними повідомленнями; після відповіді запускаємо їх самі
    property bool checking: false   // перевіряємо ключ або питаємо моделі
    property string fault: ""       // чому не вийшло з ключем
    // тека належить розмові: у ній він читає без запитань. Про решту питає; дозволене «Не питати знову» лежить у may
    readonly property string dir: chat?.dir ?? ""
    property var asking: null       // зміна, яка чекає на дозвіл
    property string step: ""        // що робить зараз
    property var did: []            // що вже змінено в цій відповіді
    property var undoing: null
    signal answered()
    signal point(var at)             // курсор ШІ: де він зараз, false щоб сховати
    signal voiceState(string text)   // розмова голосом при закритому меню
    signal asked()
    property bool hand: false       // справжню мишку зараз веде він
    property double handAt: 0       // коли відпустив
    property bool kept: false       // меню відкрив він сам, тож перед знімком воно лишається
    property var spot: null         // де стоїть курсор, якому сказали лишитись
    onHandChanged: if (!hand) handAt = Date.now()
    onPoint: p => spot = p && p.stay ? p : p === "gone" || !p && !voiceLive ? null : spot
    signal hide()                   // меню має сховатись, бо він дивиться на екран
    signal show()
    property bool menuOpen: false
    property bool hid: false
    readonly property var may: chat?.may ?? ({})
    readonly property var free: {
        const l = []
        if (free4) return [L.t("усе (з налаштувань)")]
        if (may.screen) l.push(L.t("екран")); if (may.input) l.push(L.t("миша й клавіатура")); if (may.desk) l.push(L.t("вікна й програми")); if (may.run) l.push(L.t("команди")); if (may.edit) l.push(L.t("зміни файлів")); if (may.delete) l.push(L.t("видалення")); if (may.move) l.push(L.t("перенесення")); if (may.settings) l.push(L.t("зміни налаштувань"))
        return l.concat((may.out ?? []).concat(may.key ?? []).filter((x, i, all) => all.indexOf(x) === i).map(near))
    }
    signal joined()                 // ключ підійшов

    function say(code, text) {
        const n = who[by]?.name ?? ""
        return ({ key: L.t("Ключ не підійшов. Перевір його або встав інший"), money: L.t("На рахунку закінчились гроші"), denied: L.t("Цей ключ не має доступу до такої моделі"),
            model: L.t("Такої моделі більше нема. Вибери іншу"), long: L.t("Розмова задовга. Почни нову"), limit: L.t("Забагато запитів або скінчився ліміт. Спробуй трохи згодом"),
            net: L.t("Немає зв’язку. Перевір інтернет"), noollama: L.t("Ollama не запущена. Увімкни її й спробуй ще раз"), slow: L.t("Відповіді довго немає. Спробуй ще раз"),
            lost: L.t("Зв’язок обірвався посеред відповіді"), cut: L.t("Відповідь завелика й обірвалась"), nodir: L.t("Цю теку відкрити не можна. Вибери іншу"), notools: L.t("Ця модель не вміє працювати з файлами. Вибери іншу або прибери теку"), noeyes: L.t("Ця модель не вміє дивитись на картинки. Вибери іншу"), steps: L.t("Забагато кроків за раз. Напиши «далі», і він продовжить"), refusal: L.t("Модель відмовилась на це відповідати"),
            nomodels: L.t("Ollama працює, але моделей ще немає. Скачай якусь: ollama pull"),
            badfile: L.t("Вкладення недоступне або його формат не підтримується"), nospace: L.t("Стіл ШІ не відповів. Вимкни його й увімкни знову") })[code] ?? n + ": " + (text || L.t("щось пішло не так"))
    }

    // ── воркспейс ШІ: справжній стіл Hyprland, на якому ШІ має власні курсор і клавіатуру (scripts/driftai.py) ──
    property int space: 0           // 0: ШІ працює на екрані людини
    property bool spaceBusy: false  // плагін ще збирається чи вмикається
    property string spaceFault: ""
    property bool own: false        // поточна відповідь працює на своєму воркспейсі
    property bool pip: false        // віконце з видом на стіл ШІ поверх програм (AiPip.qml)
    function giveSpace(n) {
        if (busy) return
        spaceFault = ""; space = n
        spaceRun(["on", String(n)])
    }
    function freeSpace() {
        if (busy && own) stop()
        space = 0
        spaceRun(["off"])
    }
    function spaceRun(args) {
        if (aispace.running) { aispace.next = args; return }      // спершу хай закінчить попереднє
        spaceBusy = true
        aispace.command = ["python3", Quickshell.shellPath("scripts/driftai.py")].concat(args); aispace.running = true
    }
    function spaceDone(text) {
        if (aispace.next) return      // відповідь уже застаріла
        let d; try { d = JSON.parse(text) } catch (e) { d = { error: "failed" } }
        if (!d.error) { space = d.ws ?? 0; return }
        if (aispace.command[2] !== "on") return
        space = 0
        spaceFault = ({ nogcc: L.t("Потрібен пакет base-devel"), noheaders: L.t("Потрібен пакет base-devel"), build: L.t("Плагін не зібрався під цю версію Hyprland"), nohypr: L.t("Не знайдено Hyprland") })[d.error] ?? L.t("Стіл ШІ не запустився")
        Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("Стіл ШІ"), spaceFault])
    }
    Process {
        id: aispace
        property var next: null
        stdout: StdioCollector { onStreamFinished: a.spaceDone(text) }
        onRunningChanged: if (!running) Qt.callLater(() => {
            if (aispace.running) return
            a.spaceBusy = false
            const args = aispace.next; aispace.next = null
            if (args) a.spaceRun(args)
        })
    }

    function near(d) { const h = Quickshell.env("HOME"); return d === h ? "~" : d.startsWith(h + "/") ? "~" + d.slice(h.length) : d }
    function give(d) { if (busy) return; if (!chat) fresh(); const id = cur; chats = chats.map(c => c.id === id ? Object.assign({}, c, { dir: d }) : c); saver.restart() }
    function allowed(id, may) { chats = chats.map(c => c.id === id ? Object.assign({}, c, { may: may }) : c); saver.restart() }
    function forgetMay() { chats = chats.map(c => Object.assign({}, c, { may: {} })); saver.restart() }
    function askAgain() { if (!busy) allowed(cur, {}) }
    readonly property var all4: ({ screen: true, input: true, desk: true, settings: true, run: true, edit: true, "delete": true, move: true })
    function allow(may) { return free4 ? Object.assign({}, may, all4) : may }
    // «ніколи не питати»: відповідаємо самі. Небезпечне й секретне лише з другим перемикачем
    function silent(d) {
        if (!free4 || (!risky && (d.danger || d.grant?.key))) return false
        const to = voiceLive ? voice : talk
        to.write(JSON.stringify({ ask: d.ask, ok: true, always: false }) + "\n"); return true
    }
    function reply(ok, always) {
        if (!asking) return
        if (ok && always) {
            const m = Object.assign({}, chats.find(c => c.id === busyIn)?.may)
            for (const k in asking.grant) m[k] = asking.grant[k] === true ? true : (m[k] ?? []).concat(asking.grant[k])
            allowed(busyIn, m)
        }
        const to = voiceLive ? voice : talk
        to.write(JSON.stringify({ ask: asking.ask, ok: ok, always: ok && !!always }) + "\n"); asking = null
    }
    Timer { id: veil; interval: 650; onTriggered: (a.voiceLive ? voice : talk).write(JSON.stringify({ ask: "shoot" }) + "\n") }
    function unveil() { veil.stop() }
    // меню не скаче після кожної дії: повертається один раз, коли відповідь готова
    function back2() { veil.stop(); if (hid) { hid = false; show() } }
    // ── розмови ──
    function fresh() { if (chats[0] && chats[0].msgs.length === 0) { cur = chats[0].id; return } const id = Date.now(); chats = [{ id: id, title: "", msgs: [] }].concat(chats).slice(0, 60); cur = id }
    function drop(id) {
        if (busy && busyIn === id) stop()
        chats = chats.filter(c => c.id !== id); if (cur === id) cur = chats[0]?.id ?? 0; saver.restart()
        pending = pending.filter(x => x !== id)
    }
    function edit(id, f) { chats = chats.map(c => c.id === id ? Object.assign({}, c, { msgs: f(c.msgs) }) : c); saver.restart() }
    function send(text, files) {
        text = text.trim(); files = Array.isArray(files) ? files : []
        if ((!text && !files.length) || !ready) return false
        hangup("")
        if (!chat) fresh()
        const id = cur; sending = true; Qt.callLater(() => sending = false)
        // попередня відповідь ще йде: репліка чекає своєї черги (wait)
        const wait = busy || talk.running
        const title = text ? text.split("\n")[0].slice(0, 60) : files[0]?.name || L.t("Вкладення")
        chats = chats.map(c => c.id === id ? Object.assign({}, c, { title: c.title || title, msgs: c.msgs.concat(Object.assign({ role: "user", content: text }, files.length ? { files: files } : {}, wait ? { wait: true } : {})) }) : c)
        // розмова, у якій щойно писали, стає першою
        chats = [chat].concat(chats.filter(c => c.id !== id)); saver.restart()
        if (wait) line(id); else start(id)
        return true
    }
    function line(id) { pending = pending.filter(x => x !== id).concat(id); if (!busy) next.restart() }
    function again() { if (busy || !ready || !chat) return; edit(cur, m => m.filter((x, i) => !(i === m.length - 1 && x.role === "assistant"))); if (talk.running) line(cur); else start(cur) }
    function start(id) {
        pending = pending.filter(x => x !== id)
        if (chats.find(c => c.id === id)?.msgs.some(m => m.wait)) edit(id, l => l.map(m => { if (!m.wait) return m; const x = Object.assign({}, m); delete x.wait; return x }))
        live = pile = step = ""; asking = null; did = []; edge = 0; over = false; busyIn = id; busy = true; talk.ended = false
        const c = chats.find(c => c.id === id)
        const l = history(c)
        own = space > 0
        talk.query = JSON.stringify({ who: by, model: model, talk: l, dir: c.dir || undefined, may: allow(c.may), voice: spoken || undefined, space: own ? space : undefined }); talk.running = true
    }
    function history(c) {
        // порожні й невдалі відповіді не посилаємо; двоє «user» поспіль зливаємо
        const l = []
        let note = ""
        for (const m of c.msgs) {
            // що сталося з файлами, модель сама не пам'ятає
            if (m.did?.length) note += "[Driftline: what you did in your previous reply: " + m.did.map(d => d.kind + " " + d.path + (d.back ? " (the user then undid this)" : "")).join("; ") + "]\n\n"
            if (!m.content && !m.files?.length) continue
            let t = m.content; if (m.role === "user") { t = note + t; note = "" }
            if (l.length && l[l.length - 1].role === m.role && !l[l.length - 1].files?.length && !m.files?.length)
                l[l.length - 1].content += "\n\n" + t
            else l.push({ role: m.role, content: t, files: m.files ?? [] })
        }
        return l
    }
    function finish(bad) {
        if (!busy) return
        flow.stop(); live += pile; pile = ""; over = false; edge = 0; busy = false; talk.ended = true
        const m = { role: "assistant", content: live.trim() }; if (bad) m.bad = bad
        if (did.length) m.did = did
        asking = null; step = ""; did = []; back2(); point(false)
        if (m.content || bad || m.did) edit(busyIn, l => { const i = l.findIndex(x => x.wait); return i < 0 ? l.concat(m) : l.slice(0, i).concat(m, l.slice(i)) })   // відповідь стає перед репліками, що чекають
        live = ""; answered()
        if (pending.length) next.restart()
    }
    function stop() { if (voiceLive) { hangup(""); return } if (!busy) return; const had = live + pile; finish(had.trim() ? "" : L.t("Зупинено")); talk.running = false }

    Process {
        id: talk
        property string query
        property bool ended: true
        command: ["python3", Quickshell.shellPath("scripts/ai.py"), "chat"]; stdinEnabled: true
        onStarted: { write(query + "\n"); query = "" }
        stdout: SplitParser { onRead: line => {
            if (talk.ended) return
            let d; try { d = JSON.parse(line) } catch (e) { return }
            if (a.work(d)) return
            if (d.turn) { a.step = ""; if (a.live + a.pile && !/\n\n$/.test(a.live + a.pile)) a.pile += "\n\n" }
            else if (d.t) { a.pile += d.t; if (!flow.running) flow.start() }
            else if (d.done) { talk.ended = true; a.over = true; if (!flow.running) flow.start() }
            else if (d.error) a.finish(a.say(d.error, d.text))
        } }
        onExited: if (!ended) a.finish(a.say("lost"))
    }
    Timer {
        id: next
        interval: 100; repeat: true
        onTriggered: {
            if (!a.pending.length || a.busy) { next.stop(); return }
            if (talk.running) return
            const id = a.pending[0]
            if (a.ready && a.chats.some(c => c.id === id)) { next.stop(); a.start(id) }
            else a.pending = a.pending.filter(x => x !== id)
        }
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

    // запит дозволу, знімок, курсор і кроки: однаково для чату й живого голосу
    function work(d) {
        if (d.ask) { if (!silent(d)) { asking = d; step = ""; asked() } }
        // меню закрите: чекати, доки воно сховається, нема чого
        else if (d.shoot === true) { step = L.t("Працює з екраном"); veil.interval = menuOpen && !kept ? 600 : 90; hide(); veil.restart() }
        else if (d.cancel) { if (asking) reply(false, false); step = "" }
        else if (d.shoot === false) unveil()
        else if (d.hand !== undefined) hand = d.hand
        else if (d.point !== undefined) point(d.point)
        else if (d.step) step = doing(d.step, d.path)
        else if (d.did) did = did.concat(d.did)
        else return false
        return true
    }
    // ── жива розмова (Gemini Live): звук ходить напряму, тут лише текст для чату й дозволи ──
    property bool voiceLive: false
    property bool liveUp: false     // з'єднання вже є
    property string vstate: ""      // start, listen, wait, speak, work
    property string heard: ""       // що ти щойно сказав
    property real level: 0          // гучність мікрофона, 0…1
    signal liveFailed()             // не з'єдналось: вкладка слухає по-старому
    // ── ім'я: чекає «Дріфті» на цьому ПК. На час розмови не вимикається, а лише не слухає: інакше після неї ще кілька секунд глухий ──
    property bool wake: false       // увімкнено в налаштуваннях і зараз можна слухати
    property string wakeLang: "en"
    property bool waiting: false    // ім'я почули, прохання ще дослуховуємо
    property var handed: null       // саме прохання, "" якщо лише покликали
    property bool deaf: false       // немає чим слухати, вдруге не пробуємо
    readonly property bool idle: !voiceLive && !voice.running
    signal called()
    signal requested(string text)   // живої розмови немає, а прохання є
    onWakeChanged: { deaf = false; waiting = false }
    onWakeLangChanged: if (ear.running && !waiting) ear.signal(15)      // починає слухати новою мовою
    onIdleChanged: if (ear.running && !waiting) ear.write(idle ? "1\n" : "0\n")
    Process {
        id: ear
        stdinEnabled: true
        // решта ШІ під час розмови тримають власний whisper: двох у пам'яті не треба
        running: a.wake && a.ready && !a.deaf && !nap.running && (a.idle || a.waiting || a.by === "gemini")
        command: ["python3", Quickshell.shellPath("scripts/wake.py"), a.wakeLang]
        onStarted: if (!a.idle) write("0\n")
        stdout: SplitParser { onRead: line => {
            let d; try { d = JSON.parse(line) } catch (e) { return }
            if (d.name) { if (!a.idle) return; a.waiting = true; a.handed = null; Sfx.play("on"); a.voiceState(L.t("Слухаю…")); a.called() }
            else if (d.go !== undefined) { a.waiting = false; a.pass(d.go); rouse.restart() }
            else if (d.error) { a.deaf = true; Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("Не можу слухати ім’я"), L.t("Потрібен whisper і його модель на цьому ПК")]) }
        } }
        onExited: { if (a.waiting) { a.waiting = false; a.pass("") } nap.restart() }
    }
    function pass(t) {
        handed = t
        if (voiceLive) { if (voice.running) voice.write(JSON.stringify({ ask: "first", text: t }) + "\n") }
        else if (t) requested(t)
    }
    Timer { id: nap; interval: 1000 }      // мікрофон зник чи щось упало: не крутимось без упину
    Timer { id: rouse; interval: 1500; onTriggered: if (a.idle && ear.running) ear.write("1\n") }      // розмова так і не почалась
    function talkStart(lang, called) {
        if (!ready || voiceLive || voice.running) return false
        if (busy) stop()
        if (!chat) fresh()
        if (!called) handed = null
        live = pile = step = heard = ""; asking = null; did = []; edge = 0; over = false; busyIn = cur
        const c = chats.find(c => c.id === cur)
        own = space > 0
        voice.query = JSON.stringify({ talk: history(c), dir: c.dir || undefined, may: allow(c.may), lang: lang, model: model, voice: tone, narrate: narrate, called: called === true || undefined, space: own ? space : undefined }); voice.who = by
        liveUp = false; vstate = "start"; voiceLive = true; busy = true; voice.running = true
        return true
    }
    // одна пара «сказав — відповів» стає звичайними репліками розмови
    function commit(bad) {
        flow.stop()
        const said = heard.trim(), back = (live + pile).trim(), l = []
        if (said) l.push({ role: "user", content: said })
        if (back || did.length || bad) { const m = { role: "assistant", content: back }; if (bad) m.bad = bad; if (did.length) m.did = did; l.push(m) }
        live = pile = heard = ""; edge = 0; did = []
        if (!l.length) return
        chats = chats.map(c => c.id === busyIn ? Object.assign({}, c, { title: c.title || said.slice(0, 60) || L.t("Розмова голосом"), msgs: c.msgs.concat(l) }) : c)
        const now = chats.find(c => c.id === busyIn)
        if (now) chats = [now].concat(chats.filter(c => c.id !== busyIn))
        saver.restart()
    }
    function hangup(bad) {
        if (!voiceLive) return
        commit(bad)
        voiceLive = false; busy = false; vstate = ""; level = 0; asking = null; step = ""; veil.stop(); hid = false; hand = false; point(false)
        voice.running = false
        if (pending.length) next.restart()
    }
    Process {
        id: voice
        property string query
        property string who: "gemini"
        command: ["python3", Quickshell.shellPath("scripts/live.py"), who]; stdinEnabled: true
        onStarted: { const c = JSON.parse(query).called; write(query + "\n"); query = ""; if (c && !a.waiting) write(JSON.stringify({ ask: "first", text: a.handed || "" }) + "\n") }
        stdout: SplitParser { onRead: line => {
            if (!a.voiceLive) return
            let d; try { d = JSON.parse(line) } catch (e) { return }
            if (a.work(d)) return
            if (d.level !== undefined) a.level = d.level
            else if (d.state) { a.vstate = d.state; if (d.state !== "work") a.step = "" }
            else if (d.heard) a.heard += d.heard
            else if (d.t) { a.pile += d.t; if (!flow.running) flow.start() }
            else if (d.turn || d.cut) a.commit("")
            else if (d.ready) a.liveUp = true
            else if (d.idle) a.hangup("")
            else if (d.error) { const up = a.liveUp; a.hangup(up ? a.say(d.error, d.text) : ""); if (!up) a.liveFailed() }
        } }
        onExited: if (a.voiceLive) { const up = a.liveUp; a.hangup(up ? a.say("lost") : ""); if (!up) a.liveFailed() }
    }
    function shush() { if (voiceLive) voice.signal(10) }      // перебити кнопкою
    function doing(what, path) {
        return ({ list_files: L.t("Дивиться, які є файли"), read_file: L.t("Читає ") + path, search_files: L.t("Шукає ") + path, edit_file: L.t("Міняє ") + path, write_file: L.t("Пише ") + path, delete_file: L.t("Видаляє ") + path, move_file: L.t("Переносить ") + path, click: L.t("Клацає"), cursor: L.t("Веде курсор"), scroll: L.t("Гортає"), type_text: L.t("Друкує"), open_chat: L.t("Відкриває чат") + " " + path, press_keys: L.t("Натискає клавіші"), window: L.t("Керує вікнами"), workspace: L.t("Керує вікнами"), open_app: L.t("Відкриває") + " " + path, open_link: L.t("Відкриває сторінку"), read_page: L.t("Читає сторінку"), download: L.t("Завантажує"), open_file: L.t("Відкриває") + " " + path, plan: L.t("Обмірковує"), step_done: L.t("Перевіряє"), media: L.t("Керує музикою"), volume: L.t("Міняє звук"), brightness: L.t("Міняє яскравість"), driftline: L.t("Керує панеллю"), get_settings: L.t("Дивиться налаштування"), set_setting: L.t("Змінює налаштування"), remind: L.t("Ставить нагадування"), copy_text: L.t("Копіює"), computer_info: L.t("Дивиться стан комп’ютера"), wait: L.t("Чекає"), run_command: L.t("Виконує ") + path.split("\n")[0], see_screen: L.t("Дивиться на екран") })[what] ?? ""
    }
    // повернути файли, як були до відповіді номер at
    function undo(at) {
        const m = chat?.msgs[at]; if (undoing || !m?.did) return
        undoing = { chat: cur, at: at }; back.query = JSON.stringify({ ids: m.did.filter(d => d.id && !d.back).map(d => d.id) }); back.running = true
    }
    Process {
        id: back
        property string query
        command: ["python3", Quickshell.shellPath("scripts/ai.py"), "undo"]; stdinEnabled: true
        onStarted: { write(query + "\n"); query = "" }
        stdout: StdioCollector { onStreamFinished: {
            let d = { back: [] }; try { d = JSON.parse(text) } catch (e) {}
            const u = a.undoing; a.undoing = null
            a.edit(u.chat, l => l.map((m, i) => i !== u.at ? m : Object.assign({}, m, { did: m.did.map(x => d.back.indexOf(x.id) >= 0 ? Object.assign({}, x, { back: true }) : x), stuck: m.did.some(x => x.id && !x.back && d.back.indexOf(x.id) < 0) })))
        } }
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
        spaceRun(["status"])      // плагін міг лишитись у Hyprland після перезапуску оболонки
    }
}
