pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

// святковий стіл: скільки йому стояти й чи грає далі «Щедрик». Кнопки в сповіщенні й рядки в налаштуваннях
Singleton {
    id: p
    property var cfg
    signal save(string key, var value)
    signal stop()                       // прибрати стіл зараз
    readonly property bool on: !!cfg?.nyBefore?.now
    readonly property var terms: [["1 год", "1h"], ["3 год", "3h"], ["До кінця дня", "day"], ["Не прибирати", "keep"]]
    readonly property var hours: ({ "1h": 1, "3h": 3 })
    readonly property real till: (cfg?.nyFrom ?? 0) + (hours[cfg?.nyStay] ?? 0) * 3600000
    readonly property string about: cfg?.nyStay === "keep" ? L.t("Стоятиме, доки сам не прибереш") : hours[cfg?.nyStay] ? L.t("Приберу сам о ") + Qt.formatTime(new Date(till), "HH:mm") : L.t("Приберу сам, коли скінчиться 1 січня")
    function over() {
        if (!cfg.newYear) return true
        if (cfg.nyStay === "keep") return false
        const d = new Date()
        return hours[cfg.nyStay] ? Date.now() > till : !(d.getMonth() === 0 && d.getDate() === 1 || d.getMonth() === 11 && d.getDate() === 31)
    }

    // ── питаємо, чи показувати: о 21:00, ще раз о 23:50, а хто ввімкнув комп'ютер уже 1 січня, того тоді ──
    readonly property var answers: [["Показати", "yes"], ["Без музики", "mute"], ["Не треба", "no"]]
    function plan(year) { return cfg.nyPlanYear === year && cfg.nyPlan ? cfg.nyPlan : "ask" }
    function due() { const d = new Date(); return d.getFullYear() + (d.getMonth() ? 1 : 0) }     // рік, з яким вітаємо

    // ── музика ──
    // ny: відлік, салют і решта «Щедрика» одним файлом. Скажуть «грати далі»: просто не стихає. Стихла: ny-more веде з того ж місця
    readonly property bool keep: cfg?.nyMusic === true
    readonly property bool playing: song.running || more.running
    property real age: 0                // скільки секунд уже грає
    Timer { interval: 500; repeat: true; running: p.playing; onTriggered: p.age += 0.5 }
    readonly property int shy: song.tune === "ny" ? 14 : 4      // доти кнопку вимкнення не показуємо: відлік і удар
    onPlayingChanged: age = 0
    property bool late: false           // вітання вже скінчилось, без «далі» музики не буде
    readonly property real level: Math.min(1, (cfg?.uiVolume ?? 0.4) * 1.6)
    function begin(tune) { fade.stop(); if (more.running) return; late = false; song.running = false; song.tune = tune; song.running = true }
    function settle() { late = true; if (!keep) hush(1600) }            // кінець салюту
    function off() { late = true; if (keep) save("nyMusic", false); else hush(350) }
    function music(play) { save("nyMusic", play) }
    function hush(ms) { if (!playing) return; if (!node?.audio) { cut(); return } from = node.audio.volume; k = 1; fade.duration = ms; fade.restart() }
    function cut() { fade.stop(); song.running = false; more.running = false }
    onKeepChanged: {
        if (!keep) { if (late || more.running) hush(350); return }
        if (fade.running) { fade.stop(); if (node?.audio) node.audio.volume = from }
        else if (!playing) more.running = true
    }
    // власний потік шукаємо за назвою; wireplumber не має запам'ятовувати його гучність, бо наприкінці вона нуль
    readonly property var node: playing ? Pipewire.nodes.values.find(n => n.name === "driftline-carol") ?? null : null
    PwObjectTracker { objects: p.node ? [p.node] : [] }
    property real from: 1
    property real k: 1
    onKChanged: if (fade.running && node?.audio) node.audio.volume = from * k
    NumberAnimation { id: fade; target: p; property: "k"; from: 1; to: 0; onFinished: p.cut() }
    component Tune: Process {
        property string tune
        command: ["pw-play", "--latency", "200ms", "-P", "{ node.name = driftline-carol, state.restore-props = false }", "--volume", String(p.level), Quickshell.shellPath("assets/sounds/" + tune + ".ogg")]
    }
    Tune { id: song; onExited: if (p.keep) again.restart() }
    Tune { id: more; tune: "ny-more"; onExited: if (p.keep) again.restart() }
    Timer { id: again; interval: 300; onTriggered: if (p.keep && !p.playing) more.running = true }

    // як у Updates: сповіщення з власними кнопками, малює Notifications.qml
    property int asks: 0                // нове запитання прибирає старе
    function ask() {
        asks++
        const jan = new Date().getMonth() === 0
        Quickshell.execDetached(["notify-send", "-a", "Driftline", "-h", "string:" + Updates.mark + ":nyask", jan ? L.t("Показати новорічне вітання?") : L.t("Привітати з Новим роком опівночі?"), jan ? L.t("Перейдемо на порожній стіл, салют і музика") : L.t("За 10 секунд до півночі перейдемо на порожній стіл")])
    }
    function tell() { Quickshell.execDetached(["notify-send", "-a", "Driftline", "-h", "string:" + Updates.mark + ":feast", L.t("Святковий стіл"), L.t("Скільки йому стояти, обереш у Налаштуваннях → Анімації")]) }
}
