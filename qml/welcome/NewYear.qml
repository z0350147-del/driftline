import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import qs.qml.core
import qs.qml.widgets

// Новий рік: за 10 секунд до півночі відлік, о 00:00 екран розлітається на скалки, а під ним уже святковий стіл.
// Замок, гра чи фільм на весь екран: чекаємо, доки звільниться, і вітаємо тоді ж, 1 січня, один раз.
// Свій вигляд лежить у nyBefore і вертається сам, щойно скінчиться 1 січня або вимкнуть перемикач
Scope {
    id: ny
    property var cfg
    property size desk              // стіл із віджетами, під який рахуємо розкладку
    property bool ready: false
    property bool busy: false
    signal seen(int year)
    signal store()                  // записати налаштування

    property bool run: false
    property real at: 0             // мить, коли настає рік
    property real left: 99          // секунд до неї
    property int year: 0
    property bool told: false
    property bool sung: false       // музику вже пущено
    readonly property real lag: 0.1 // стільки минає від запуску pw-play до звуку
    property bool trial: false      // показ із налаштувань чи команди
    readonly property bool show: run && !busy && left <= 10
    readonly property int count: Math.ceil(left)
    readonly property bool dressed: cfg.nyBefore?.now !== undefined && cfg.nyBefore?.now !== null

    // стіл ще святковий із минулого разу: вертаємо свій, щоб опівночі знову було що міняти
    function start(time, y) { if (cfg.nyBefore) undress(); at = time; year = y; left = (at - Date.now()) / 1000; sung = false; told = false; run = true }
    function look() {
        if (!ready || run) return
        const d = new Date(), y = d.getFullYear(), day = d.getMonth() === 0 && d.getDate() === 1
        if (cfg.nyBefore && (!dressed || Party.over())) undress()
        if (cfg.nyPlan && cfg.nyPlanYear !== Party.due()) cfg.nyPlan = ""      // відповідь була про минулий рік
        if (busy || !cfg.newYear) return
        const eve = d.getMonth() === 11 && d.getDate() === 31, plan = Party.plan(Party.due()), hm = d.getHours() * 100 + d.getMinutes()
        if (plan === "yes" || plan === "mute") {
            if (eve && hm === 2359) { trial = false; start(new Date(y + 1, 0, 1).getTime(), y + 1) }
            else if (day && cfg.nySeen !== y) start(Date.now() + 1200, y)
        } else if (plan === "ask") {
            // без відповіді нічого не показуємо: людина може бути зайнята
            const turn = eve ? (hm >= 2350 ? 2 : hm >= 2100 ? 1 : 0) : day && cfg.nySeen !== y ? 3 : 0, mark = Party.due() * 10 + turn
            if (turn && cfg.nyAsked < mark) { cfg.nyAsked = mark; store(); Party.ask() }
        }
    }
    onReadyChanged: { if (ready && cfg.nyMusic) cfg.nyMusic = false; look() }      // після входу в систему саме не заграє
    onBusyChanged: if (busy) { if (left <= 10) run = false } else look()
    Connections { target: ny.cfg; function onNyPlanChanged() { Qt.callLater(ny.look) } function onNewYearChanged() { if (!ny.cfg.newYear) ny.run = false; ny.look() } }
    // не SystemClock: він не помічає, що комп'ютер спав або годинник перевели
    Timer { interval: 15000; repeat: true; running: ny.ready && !ny.run; onTriggered: ny.look() }
    Timer {
        interval: ny.left > 11 ? 500 : 16; repeat: true; running: ny.run
        onTriggered: {
            ny.left = (ny.at - Date.now()) / 1000
            ny.sing()
            if (ny.left > 70 || ny.left < -60) ny.run = false       // годинник перевели або комп'ютер спав
            else if (ny.show && ny.left <= 0.5 && !ny.dressed) ny.dress()   // знімок старого столу вже зверху, переодягання не видно
            else if (ny.left < -14.5 && !Party.late) Party.settle()
            else if (ny.left < -11 && ny.dressed && !ny.told) { ny.told = true; Party.tell() }
            else if (ny.left < -17) {
                ny.run = false
                if (new Date().getFullYear() === ny.year) ny.seen(ny.year)
            }
        }
    }
    // left не чіпаємо: вікно ще мить живе, і відлік у ньому спалахнув би тріщинами
    onRunChanged: if (!run) { if (!Party.late) Party.settle(); if (cfg.nyBefore && !dressed) undress(); Qt.callLater(look) }
    onShowChanged: if (show) { clear(); if (!cfg.nyBefore) keep() }
    // вікна заважали б: на кожному моніторі переходимо на порожній стіл
    function clear() {
        const was = Hyprland.focusedMonitor?.name, go = n => Hyprland.dispatch('hl.dsp.focus({ monitor = "' + n + '" })')
        let moved = false
        for (const m of Hyprland.monitors.values) {
            if (!m.activeWorkspace?.toplevels.values.length) continue
            if (Hyprland.monitors.values.length > 1) { go(m.name); moved = true }
            Hyprland.dispatch('hl.dsp.focus({ workspace = "empty" })')
        }
        if (moved && was) go(was)
    }
    Connections { target: Party; function onStop() { if (ny.cfg.nyBefore) ny.undress() } }
    onCountChanged: {
        if (!show) return
        if (count > 0 && count <= 10 && !dressed && cfg.nyBefore) { const c = tones[count - 1]; cfg.color1 = c; cfg.color2 = c }
    }
    // раніше за картинку: поки малюється перша цифра, звук уже йде
    function sing() {
        if (sung || busy || left > 10 + lag || left <= 9.6 && left > lag) return
        sung = true
        if (!cfg.dnd && cfg.uiSounds && !(Party.plan(year) === "mute" && !trial)) Party.begin(left > lag ? "ny" : "ny-party")
    }

    // ── вигляд: кожної секунди відліку нова барва, опівночі все інше ──
    readonly property var tones: ["#ffffff", "#ffd35c", "#ff5c7a", "#ff8a3d", "#ffd35c", "#8dff6a", "#3dffc8", "#4cc3ff", "#8f7bff", "#ff6bd6"]
    readonly property var keys: ["color1", "color2", "background", "textColor", "cardColor", "matugen", "autoTheme", "islandColor", "widgetSkin", "widgets"]
    readonly property var feast: [["clock", "big", 460, 150, 1, true], ["shape", "date", 471, 570, 1.15], ["shape", "weather", 784, 607, 1.05], ["moon", "disc", 1201, 571, 1.4, true], ["viz", "wave", 0, 824, 1.6, true]]
    function pick() { const o = {}; for (const k of keys) o[k] = JSON.parse(JSON.stringify(cfg[k])); return o }
    function wear(o) { for (const k of keys) if (o[k] !== undefined) cfg[k] = o[k]; paint() }
    function paint() { const h = c => String(c).slice(-6); Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/apply.sh"), h(cfg.color1), h(cfg.color2), h(cfg.background), h(cfg.textColor)]) }
    function keep() { cfg.nyBefore = { was: pick() }; store() }
    function dress() {
        if (!cfg.nyBefore) keep()
        const was = cfg.nyBefore.was
        wear({ color1: "#ffcf5c", color2: "#ff7a9c", background: "#f2090d24", textColor: "#fff5dc", cardColor: "#14ffffff", matugen: false, autoTheme: false, islandColor: "theme", widgetSkin: "glass", widgets: WidgetSets.build(feast, desk.width, desk.height) })
        cfg.nyBefore = { was: was, now: pick(), wall: cfg.wallpaper }; cfg.nyFrom = Date.now(); store()
    }
    // що людина за цей час поміняла сама, лишається
    function undress() {
        const b = JSON.parse(JSON.stringify(cfg.nyBefore)), o = {}
        if (b.was) for (const k of keys) if (!b.now || WidgetSets.flat(b.now[k]) === WidgetSets.flat(cfg[k])) o[k] = b.was[k]
        if (b.now && b.was && cfg.deskBefore?.list && WidgetSets.flat(cfg.deskBefore.list) === WidgetSets.flat(b.now.widgets)) cfg.deskBefore = { list: b.was.widgets }
        cfg.nyBefore = null; cfg.nyMusic = false; wear(o); store()
    }

    Variants {
        model: ny.show ? Screens.all : []
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusiveZone: Screens.over
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}         // працювати не заважає: миша й клавіатура йдуть у вікна
            color: "transparent"
            NewYearView { anchors.fill: parent; screen: modelData; rest: ny.left; count: ny.count; year: ny.year; name: ny.cfg.nick; accent: ny.left > 0 && !ny.dressed ? ny.cfg.color1 : "#ffcf5c" }
        }
    }
}
