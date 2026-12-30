pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// оновлення: питає GitHub про останній випуск, а ставить його update.sh
Singleton {
    id: u
    property var cfg
    property bool calm: true        // можна перезапустити панель: екран не заблоковано, запис не йде
    property bool quiet: true       // можна зробити це без людини: ще й нічого не відкрито
    readonly property string repo: "z0350147-del/driftline"
    readonly property string site: "https://github.com/" + repo + "/releases"
    readonly property string version: own.text().trim() || "0"
    readonly property string result: Quickshell.statePath("update.result")

    property var known: ({})        // tag, notes, at, told, skip: пережило перезапуск
    readonly property string latest: (known.tag ?? "").replace(/^v/, "")
    readonly property bool fresh: newer(latest, version)
    property string mode: ""        // ok, dirty, zip; кнопка не чіпає own, foreign, nogit
    readonly property bool can: ["", "ok", "dirty", "zip"].indexOf(mode) >= 0
    property string lack: ""        // програми, яких бракує, через пробіл
    property string phase: ""       // fetch, pkgs, restart або порожньо
    readonly property real progress: phase === "fetch" ? 0.35 : phase === "pkgs" ? 0.65 : phase === "restart" ? 0.95 : 0
    property string error: ""       // net, offline, dirty, diverged, busy, broken, merge, pkgs
    // чому не вийшло, людськими словами
    readonly property string why: ({ net: L.t("GitHub не відповідає. Перевір інтернет і спробуй ще раз"), offline: L.t("Не вдалося завантажити. Перевір інтернет"), busy: L.t("Спершу зупини запис екрана"),
             broken: L.t("Нова версія не запустилась, тому повернув попередню"), merge: L.t("Git не зміг поставити нову версію, лишилась попередня"),
             diverged: L.t("У твоїй копії є власні коміти, онови її через git"), dirty: L.t("Не зміг зберегти твої зміни в коді, тому нічого не чіпав"),
             pkgs: L.t("Програми не доставились. Онови систему (pacman -Syu) і затисни ще раз") })[error] ?? ""
    readonly property bool checking: ask.running
    readonly property bool busy: phase !== ""

    function newer(a, b) {
        const x = a.split(".").map(Number), y = b.split(".").map(Number)
        for (let i = 0; i < 3; i++) if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0)
        return false
    }
    function keep(o) { known = Object.assign({}, known, o); store.setText(JSON.stringify(known)) }
    function check() { if (busy || ask.running) return; error = ""; look(); ask.running = true }
    function look() { probe.running = true; needs.running = true }
    function run(auto) {
        if (busy || !fresh || !can) return
        if (!calm) { error = "busy"; return }
        error = ""; phase = "fetch"; since = Date.now()
        res.setText("fetch " + known.tag)
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/update.sh"), "run", Quickshell.shellPath(""), known.tag, String(Quickshell.processId), result, auto === true ? "auto" : ""])
    }
    // доставити програми, яких бракує; пароль питає Polkit.qml
    function supply() {
        if (busy || !lack) return
        error = ""; phase = "pkgs"; since = Date.now()
        res.setText("pkgs -")
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/update.sh"), "fill", Quickshell.shellPath(""), result])
    }
    function say(title, text) { Quickshell.execDetached(["notify-send", "-a", "Driftline", title, text]) }

    // сповіщення з кнопкою, яку треба затиснути; малює її Notifications.qml
    readonly property string mark: "x-driftline"
    function offer() { Quickshell.execDetached(["notify-send", "-a", "Driftline", "-h", "string:" + mark + ":update", L.t("Вийшов Driftline ") + latest, can ? L.t("Затисни, щоб оновити") : L.t("Подробиці в налаштуваннях, «Оновлення»")]) }

    // «Що нового» українською: частина опису між заголовками
    readonly property var news: {
        const t = known.notes ?? "", m = t.match(L.lang === "uk" ? /##\s*Українською\s*\n([\s\S]*?)(?=\n##\s|$)/ : /##\s*English\s*\n([\s\S]*?)(?=\n##\s|$)/)
        return (m ? m[1] : t).split("\n").map(l => l.replace(/^\s*[-*]\s+/, "").replace(/\*\*|`/g, "").trim()).filter(l => l)
    }

    FileView { id: own; path: Quickshell.shellPath("VERSION"); blockLoading: true; printErrors: false }
    FileView { id: store; path: Quickshell.statePath("update.json"); blockLoading: true; printErrors: false }
    // спершу те, що знали раніше, і лише потім результат: інакше він затер би збережене
    Component.onCompleted: { try { known = JSON.parse(store.text()) } catch (e) {} res.path = result }
    FileView { id: res; blockLoading: true; printErrors: false; onLoaded: u.heard(text().trim().split(" ")) }

    Process {
        id: ask
        command: ["curl", "-sf", "--max-time", "15", "https://api.github.com/repos/" + u.repo + "/releases/latest"]
        stdout: StdioCollector { onStreamFinished: {
            let r = null
            try { r = JSON.parse(text) } catch (e) {}
            if (!r || !/^v\d+(\.\d+){1,2}$/.test(r.tag_name ?? "")) { u.error = "net"; return }
            u.keep({ tag: r.tag_name, notes: String(r.body ?? "").replace(/\r/g, ""), at: Date.now() })
            if (u.fresh && u.known.told !== u.known.tag && !u.cfg?.autoUpdate) {
                u.keep({ told: u.known.tag })
                u.offer()
            }
            u.look()
        } }
    }
    Process {
        id: probe
        command: ["bash", Quickshell.shellPath("scripts/update.sh"), "mode", Quickshell.shellPath("")]
        stdout: StdioCollector { onStreamFinished: u.mode = text.trim() }
    }
    Process {
        id: needs
        command: ["bash", Quickshell.shellPath("scripts/update.sh"), "lack", Quickshell.shellPath("")]
        stdout: StdioCollector { onStreamFinished: u.lack = text.trim() }
    }

    // ── що каже update.sh; він переживає перезапуск панелі ──
    property real since: Date.now()
    property string said: ""
    function heard(w) {
        if (w.join(" ") !== said) { said = w.join(" "); since = Date.now() }
        if (w[0] === "fetch" || w[0] === "pkgs" || w[0] === "restart") {
            // скрипт зник разом із комп'ютером: не чекаємо вічно
            if (Date.now() - since > 200000) { phase = ""; res.setText("idle") } else phase = w[0]
        } else if (w[0] === "done") {
            phase = ""; res.setText("idle")
            keep({ report: version })
            if (w[2] === "kept") say(L.t("Твої зміни в коді не підійшли до нової версії"), L.t("Вони цілі, лежать у ") + "~/.local/state/driftline/changes")
        } else if (w[0] === "filled") {
            phase = ""; res.setText("idle"); look()
            say(L.t("Програми доставлено"), L.t("Тепер працює все"))
        } else if (w[0] === "idle") {
            phase = ""
        } else if (w[0] === "fail") {
            phase = ""; error = w[2] ?? "merge"; res.setText("idle")
            // зламана версія сама більше не ставиться, лише кнопкою
            if (error !== "busy" && error !== "offline" && error !== "pkgs") keep({ skip: w[1] })
            if (error === "broken") say(L.t("Оновлення не вдалося"), L.t("Повернув попередню версію"))
        }
    }
    Timer { interval: 700; repeat: true; running: u.busy; onTriggered: res.reload() }

    readonly property bool watching: cfg?.updCheck === true || cfg?.autoUpdate === true
    Timer { interval: 25000; running: true; onTriggered: { u.look(); tick.start() } }
    // після запуску питаємо майже одразу, далі раз на годину
    Timer {
        id: tick
        interval: 60000; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!u.watching || u.busy) return
            if (Math.abs(Date.now() - (u.known.at ?? 0)) > (u.tried ? 3600000 : 300000) && Date.now() - u.tried > 1800000) { u.tried = Date.now(); u.check(); return }
            if (u.cfg.autoUpdate && u.fresh && u.mode === "ok" && u.quiet && u.known.skip !== u.known.tag && Date.now() - u.pushed > 1800000) { u.pushed = Date.now(); u.run(true) }
        }
    }
    property real tried: 0
    property real pushed: 0

    // update.sh питає version після перезапуску: не перейменовувати
    IpcHandler {
        target: "updates"
        function version(): string { return u.version }
        function calm(): string { return u.calm ? "yes" : "no" }
        function check(): void { u.check() }
        function run(): void { u.run() }
        function state(): string { return JSON.stringify({ version: u.version, latest: u.latest, fresh: u.fresh, mode: u.mode, phase: u.phase, error: u.error }) }
    }
}
