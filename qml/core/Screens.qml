pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// монітори: на якому стоїть панель і якого вона там розміру. Розмір задає run.sh при запуску, тож зміна означає швидкий перезапуск
Singleton {
    id: m
    property var cfg
    property bool may: false        // зараз можна перезапуститись: не заблоковано, не пишемо екран, не оновлюємось
    property bool fresh: false
    property int page: -1           // яку сторінку налаштувань відкрити після перезапуску
    readonly property bool quiet: Quickshell.env("DRIFT_QUIET") === "1"
    readonly property var all: Quickshell.screens.filter(o => o.name && o.name !== "FALLBACK")
    property bool loaded: false     // налаштування прочитані; до того місце каже run.sh, щоб вікна не переїжджали
    readonly property string place: loaded ? cfg.panelScreen : Quickshell.env("DRIFT_HOME") ?? ""
    readonly property var home: all.find(o => o.name === place) ?? all[0] ?? Quickshell.screens[0]
    readonly property var others: all.filter(o => o !== home)
    // інтерфейс на решті моніторів: "all" усе, "bars" острів і панель програм, "none" лише шпалера
    readonly property bool many: others.length > 0 && cfg?.others !== "none"
    // де зараз справжній острів із меню; на решті моніторів стоять легкі
    property string chair: ""
    readonly property var seat: many ? all.find(o => o.name === chair) ?? home : home
    function sit(name) { if (many && all.some(o => o.name === name)) chair = name }
    function spaceOf(o) { return Wm.monitors.values.find(x => x.name === o?.name)?.activeWorkspace ?? null }
    // стіл відкривається там, де клацнули: інакше Hyprland перескочить на монітор, де цей стіл був. Якщо його видно там, столи міняються місцями
    function go(n, o) {
        Wm.go(n, all.length < 2 ? null : o?.name)
    }
    readonly property var space: Wm.monitors.values.find(o => o.name === home?.name)?.activeWorkspace ?? Wm.focusedWorkspace
    readonly property bool covered: space?.hasFullscreen ?? false
    // на всіх екранах із віджетами є вікна: стіл майже не видно, тож проміжні кадри не малюємо
    property bool locked: false
    // на полотні driftwm між вікнами видно тло, тож там стіл закриває лише вікно на весь екран
    readonly property bool hidden: !locked && (!Wm.loose || covered) && (many ? all : [home]).every(o => (spaceOf(o)?.toplevels.values.length ?? 0) > 0)

    function parse(t) { const r = {}; for (const p of t.split(";")) { const i = p.lastIndexOf("="); if (i > 0) r[p.slice(0, i)] = Number(p.slice(i + 1)) } return r }
    readonly property var now: parse(Quickshell.env("DRIFT_SCALE") ?? "")
    readonly property real low: Math.min(...Object.values(now))
    // у скільки разів точка панелі більша за точку Hyprland
    function of(o) { return now[o?.name] ?? (Object.keys(now).length ? low : 1) }

    // «на весь екран, не зважаючи на чужі смужки»: Hyprland чекає рівно -1, а Qt множить на спільний розмір і відкидає дріб
    readonly property int over: low < 1 && Object.keys(now).length ? -2 : -1

    // програми з панелі не мають успадкувати її розмір
    readonly property var clean: ({ QT_SCALE_FACTOR: Quickshell.env("DRIFT_SCALE") === null ? Quickshell.env("QT_SCALE_FACTOR") : Quickshell.env("DRIFT_QT") || null,
        QT_SCREEN_SCALE_FACTORS: Quickshell.env("DRIFT_SCALE") === null ? Quickshell.env("QT_SCREEN_SCALE_FACTORS") : Quickshell.env("DRIFT_QTS") || null,
        DRIFT_SCALE: null, DRIFT_QT: null, DRIFT_QTS: null, DRIFT_QUIET: null, DRIFT_PAGE: null, DRIFT_FRESH: null, DRIFT_HOME: null, MALLOC_CONF: null,
        GTK_USE_PORTAL: slack ? "1" : Quickshell.env("GTK_USE_PORTAL") })
    property bool slack: Quickshell.env("GTK_USE_PORTAL") === "1"   // Slackwater стоїть: хай програми вибирають файли в ньому
    function folder(path) { run(["bash", Quickshell.shellPath("scripts/open.sh"), "files", path]) }
    function run(command, dir) { const c = { command: command, environment: clean }; if (dir) c.workingDirectory = dir; Quickshell.execDetached(c) }
    function open(app) { if (app) { if (app.command) run(app.command, app.workingDirectory); else app.execute() } }

    // ── чи пасує теперішній розмір ──
    function check(p) { page = p ?? -1; ask.restart() }
    // монітор від'єднали: острів вертається на основний і там лишається
    onAllChanged: { if (chair && !all.some(o => o.name === chair)) chair = ""; track(); ask.restart() }
    onHomeChanged: track()
    Timer { id: ask; interval: m.fresh ? 50 : 700; onTriggered: if (m.cfg) { want.running = false; want.running = true } }
    Process {
        id: want
        command: ["bash", Quickshell.shellPath("scripts/run.sh"), "want", String(m.cfg?.uiScale ?? 100)]
        stdout: StdioCollector { onStreamFinished: {
            const w = m.parse(text.trim())
            m.wrong = m.all.some(o => w[o.name] !== undefined && Math.abs(w[o.name] - m.of(o)) > 0.001)
        } }
    }
    property bool wrong: false
    // основний монітор зник (від'єднали, вимкнули): Quickshell закриває його вікна назавжди, тож запускаємось наново на тому, що є
    property string was: ""
    property bool lost: false
    function track() { if (was && !all.some(o => o.name === was)) lost = true; else if (home && all.indexOf(home) >= 0) was = home.name }
    property bool gone: false
    Timer { interval: 250; repeat: true; triggeredOnStart: true; running: (m.wrong || m.lost && m.all.length > 0) && m.may && !m.gone; onTriggered: {
        m.gone = true
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/run.sh"), "restart", String(Quickshell.processId), m.page < 0 ? "" : String(m.page), m.fresh ? "1" : ""])
    } }
}
