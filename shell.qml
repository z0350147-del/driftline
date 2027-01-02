import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import QtQuick
import qs.qml.core
import qs.qml.ai
import qs.qml.island
import qs.qml.menu
import qs.qml.apps
import qs.qml.dock
import qs.qml.lock
import qs.qml.wall
import qs.qml.settings
import qs.qml.welcome
import qs.qml.widgets
import "qml/settings/spaces.js" as Spaces

ShellRoot {
    id: root
    readonly property var theme: cfg
    readonly property var settings: ({ radius: cfg.cardRadius, background: cfg.background, accent: cfg.color1, textColor: cfg.textColor, animationMs: cfg.animationMs })
    property bool open: false
    // запуск: поки грає заставка, острів, док і віджети чекають; після неї з'являються по черзі
    property bool booting: true
    // найперший запуск: замість заставки вітання
    property bool fresh: false
    function greet() { booting = true; guard.interval = 30000; guard.restart(); hello.active = true }
    function intro() { if (fresh) { fresh = false; greet(); return } if (cfg.intro === "off") { booting = false; return } booting = true; guard.restart(); splash.active = true }
    function begin() {
        if (!once.ready || !file.loaded || once.seen) return
        once.seen = true
        if (once.played) { booting = false; return }
        once.played = true
        // розмір панелі змінили: вертаємось одразу, без заставки
        if (Quickshell.env("DRIFT_FRESH") === "1") fresh = true
        if (!Screens.quiet || fresh) { Screens.fresh = fresh; intro(); return }
        booting = false
        const p = Quickshell.env("DRIFT_PAGE"); if (p) prefs.openPage(Number(p))
    }
    PersistentProperties { id: once; reloadableId: "intro"; property bool played: false; property bool ready: false; property bool seen: false; onLoaded: { seen = false; ready = true; root.begin() } }
    Timer { id: guard; interval: 6000; running: true; onTriggered: root.booting = false }
    onBootingChanged: if (!booting) hush.restart()
    Timer { id: hush; interval: 1500; onTriggered: Sfx.ready = true }
    property alias dnd: cfg.dnd         // один вимикач: у меню, у віджеті й у налаштуваннях
    onDndChanged: writer.restart()
    // колір острова й сповіщень; у світлій темі світлий, щоб текст читався
    readonly property color skin: Theme.skin(cfg.islandColor, cfg.color1)
    property bool night: false
    // ── хто слухає, знімає чи дивиться на екран ──
    readonly property var privacy: privacyKit
    Privacy { id: privacyKit; cfg: root.theme; recording: toolsKit.recording; onStarted: (icon, text, who) => capsule.flash(icon, text, who) }
    // ── VPN ──
    readonly property var vpn: vpnKit
    Vpn { id: vpnKit; watch: root.open; onTold: (name, on) => { if (cfg.evNet) capsule.events.plug("shield", name, on, "VPN") } }
    onNetChanged: vpnKit.refresh()
    // ── автотема: вдень світла, увечері темна; міняє лише на межі, тож ручний вибір тримається до неї ──
    readonly property bool daylight: { const p = (cfg.sun || "07:00-20:00").split("-"), t = Qt.formatTime(now, "HH:mm"); return t >= p[0] && t < p[1] }
    onDaylightChanged: turnTheme()
    function themeRow() { return cfg.matugen ? "matugen" : [L.t("Свої кольори"), cfg.background.slice(-6), cfg.textColor.slice(-6), cfg.color1.slice(-6)].join("|") }
    function turnTheme() {
        const phase = daylight ? "day" : "night"
        if (!cfg.autoTheme || !file.loaded || cfg.autoPhase === phase) return
        cfg.autoPhase = phase
        const t = daylight ? cfg.themeDay : cfg.themeNight
        cfg.matugenMode = daylight ? "light" : "dark"
        if (t !== "matugen") { applyTheme(t.split("|"), true); return }
        writer.stop(); file.writeAdapter(); paint.restart()
    }
    // matugen.sh читає налаштування з файла: даємо йому записатись
    Timer { id: paint; interval: 200; onTriggered: Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/matugen.sh")]) }
    function autoTheme(on) {
        cfg.autoTheme = on; cfg.autoPhase = ""
        // теперішня тема стає денною або вечірньою, як їй личить
        if (on) {
            const light = Theme.light, mine = prefs.nameTheme(themeRow())
            if (cfg.matugen) cfg.themeDay = cfg.themeNight = "matugen"
            else if (light) cfg.themeDay = mine
            else cfg.themeNight = mine
            turnTheme()
        } else cfg.matugenMode = "dark"
        writer.restart()
    }
    property string lastNote: ""
    property var notes: []
    property int unread: 0
    readonly property var tools: toolsKit
    readonly property var agenda: agendaKit
    Binding { target: CalKit; property: "agenda"; value: agendaKit }
    property var wx: null       // повний прогноз для віджетів
    readonly property bool locked: locker.locked
    // гра чи відео на весь екран: острова й стола не видно
    readonly property bool covered: Screens.many ? Screens.spaceOf(Screens.seat)?.hasFullscreen ?? false : Screens.covered
    signal measured()           // прийшли свіжі дані про систему
    function say(icon, text) { capsule.flash(icon, text, "✓") }
    WidgetData { id: widgetData; s: root; onLockRequested: locker.lock() }
    // розмова з ШІ без відкривання меню
    IpcHandler { target: "voice"; function toggle(): void { if (cfg.aiPlace === "off") return; root.sit(); dash.talk() } }
    IpcHandler { target: "menu"; function open(tab: int): void { if (root.open && dash.tab === tab) root.open = false; else if (tab === 9 && cfg.aiPlace === "off") prefs.openPage(23); else if (tab === 9 && cfg.aiPlace !== "both" && cfg.aiPlace !== "island") root.sideChat(); else { root.sit(); dash.tab = tab; root.open = true } } }
    Tools { id: toolsKit; cfg: root.theme; onCapture: (video, quick) => snapper.start(video, quick); onWholeScreen: snapper.full(); onPickColor: pipette.start(); onTold: (icon, text, right) => capsule.flash(icon, text, right) }
    Agenda { id: agendaKit; onDue: (text, time) => capsule.flash("calendar", text, time) }
    // історія сповіщень переживає перезапуск; лежить у теці стану, не в проєкті
    FileView {
        id: noteStore; path: Quickshell.statePath("notes.json"); blockLoading: true; printErrors: false
        onLoaded: try { const l = JSON.parse(text()); if (Array.isArray(l)) root.notes = l } catch (e) {}
    }
    function keepNotes(l) { notes = l; noteStore.setText(JSON.stringify(cfg.notifKeep ? l : [])) }
    function received(n) { n.at = Math.max(n.at, (notes[0]?.at ?? 0) + 1); lastNote = n.text; unread++; keepNotes([n].concat(notes).slice(0, 100)) }
    property string updates: "…"
    property string temp: "--°C"
    // -1 там, де батареї ноутбука немає
    readonly property real battery: UPower.displayDevice?.isLaptopBattery ? UPower.displayDevice.percentage : -1
    readonly property bool charging: UPower.displayDevice?.state === UPowerDeviceState.Charging
    // заряджається: так і пишемо; від батареї: скільки лишилось (год:хв)
    readonly property string batteryText: {
        const m = Math.round((UPower.displayDevice?.timeToEmpty ?? 0) / 60)
        return charging ? L.t("Заряджається") : m > 0 ? L.t("Залишилось") + " " + Math.floor(m / 60) + ":" + String(m % 60).padStart(2, "0") : ""
    }
    readonly property string sky: { const k = wx?.current?.weather_code ?? -1; return k < 0 ? L.t("Погода") : k === 0 ? L.t("Ясно") : k < 4 ? L.t("Хмарно") : k < 50 ? L.t("Туман") : k < 70 ? L.t("Дощ") : k < 80 ? L.t("Сніг") : k < 85 ? L.t("Злива") : k < 95 ? L.t("Снігопад") : L.t("Гроза") }

    property string net: "…"
    property string layout: "?"
    readonly property bool siteThere: Shared.there     // стежимо від запуску: сайт могли відкрити й не з налаштувань
    property real cpu: 0
    property real gpu: 0
    property bool gpuOn: true        // false: карта не каже, наскільки зайнята
    function deg(t) { return t > 0 ? t + "°C" : "" }
    property real ram: 0
    property real disk: 0
    property real down: 0
    property real up: 0
    property int cpuTemp: 0
    property int gpuTemp: 0
    property string ramText: ""
    property string diskText: ""
    property real gotAll: 0      // байтів з увімкнення комп’ютера
    property real gaveAll: 0
    property var trail: []       // останні заміри для усереднення
    property real loadFed: 0
    readonly property var now: clock.date
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    property var lastPlayer: null
    readonly property var playingPlayer: Mpris.players.values.find(p => p.isPlaying) ?? null
    onPlayingPlayerChanged: if (playingPlayer) lastPlayer = playingPlayer
    readonly property var player: playingPlayer ?? (Mpris.players.values.indexOf(lastPlayer) >= 0 ? lastPlayer : Mpris.players.values[0] ?? null)

    function setVolume(v) { if (sink?.audio) sink.audio.volume = Math.max(0, Math.min(1, v)) }
    function checkUpdates() { updates = "…"; upd.running = true }
    function apps() { open = false; launcher.toggle() }

    readonly property var lyrics: lyricsKit
    Lyrics { id: lyricsKit; p: root.player }
    property var levels: []
    Process {
        id: viz
        running: !!root.player?.isPlaying && !root.covered && (!Load.busy && !Game.mute || root.open) && rate === Load.level
        command: ["cava", "-p", Quickshell.shellPath("assets/cava" + ({ low: "-low", high: "-high" }[rate] ?? "") + ".conf")]
        property string rate: Load.level
        property Timer swap: Timer { interval: 200; running: viz.rate !== Load.level; onTriggered: viz.rate = Load.level }
        stdout: SplitParser { onRead: line => root.levels = line.split(";").map(Number) }
        onRunningChanged: if (!running) root.levels = []
    }

    PwObjectTracker { objects: [root.sink] }
    property string stageTab: "eq"
    readonly property var eq: eqEngine
    Equalizer { id: eqEngine; cfg: root.theme }
    function clockText(t) { return Math.floor(t / 60) + ":" + String(Math.floor(t % 60)).padStart(2, "0") }
    // меню з клавіатури: на тому моніторі, де людина зараз
    function sit() { if (!open) Screens.sit(Wm.focusedMonitor?.name ?? "") }
    function openMusic() { dash.tab = 5; open = true }
    // клавіші музики: без playerctl, його може й не бути
    IpcHandler {
        target: "player"
        function toggle(): void { if (root.player?.canTogglePlaying) root.player.togglePlaying() }
        function next(): void { if (root.player?.canGoNext) root.player.next() }
        function prev(): void { if (root.player?.canGoPrevious) root.player.previous() }
    }
    IpcHandler {
        target: "music"
        function toggle(): void { if (root.open && dash.tab === 5) root.open = false; else { root.sit(); root.openMusic() } }
    }
    // мова: подія приходить одразу, без опитування
    Connections { target: Wm; function onRelayout(name) { root.layout = name } }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var presetKeys: ["color1", "color2", "background", "cardColor", "textColor", "radius", "cardRadius", "animationMs", "overshoot", "columns", "workspaces", "vizStyle", "wallpaper", "matugen", "matugenStyle", "matugenPick", "matugenFor", "wallAnim", "widgets", "deskSize", "lockWidgets", "lockSize", "lockLook"]
    function settingsOpen() { open = false; prefs.open = true }
    readonly property bool islandOver: hover.hovered && !open
    function save(key, value) {
        if (key.startsWith("_") && writer.running) { writer.stop(); file.writeAdapter() }
        if (key === "_place") { cfg.city = value.city; cfg.lat = value.lat; cfg.lon = value.lon; writer.restart(); return }
        if (key === "nyStay") cfg.nyFrom = Date.now()
        if (key === "nyPlan") cfg.nyPlanYear = Party.due()
        if (key === "_setwall") Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/wall.sh"), value])
        else if (key === "_autoTheme") autoTheme(value)
        else if (key === "_tint") {
            if (value.pick) { cfg.matugenPick = value.pick; cfg.matugenFor = cfg.wallpaper }
            if (value.style) cfg.matugenStyle = value.style
            if (value.mode) cfg.matugenMode = value.mode
            if (value.accent && cfg.matugen) prefs.blend(() => cfg.color1 = "#" + value.accent)   // решту порахує matugen.sh
            if (cfg.autoTheme && !cfg.matugen) { save("_matugen", true); return }
            writer.stop(); file.writeAdapter(); paint.restart()
        }
        else if (key === "_matugen" && cfg.autoTheme) {
            // разом з автотемою: зі шпалери беремо і денні, і вечірні кольори
            cfg.themeDay = cfg.themeNight = "matugen"; cfg.autoPhase = ""; turnTheme()
        }
        else if (key === "_matugen") Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/matugen.sh")])
        else if (key === "_wall") { prefs.open = false; picker.open = true }
        else if (key === "_widgetEdit") { prefs.open = false; desk.start(false) }
        else if (key === "_widgetEditLock") { prefs.open = false; desk.start(true) }
        else if (key === "_looks") prefs.openLooks(value)
        else if (key === "_run") { prefs.open = false; Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call"].concat(value.split(" "))) }
        else if (key === "_away") prefs.open = false
        else if (key === "_nyStop") Party.stop()
        else if (key === "_game") Game.hand = !Game.hand
        else if (key === "_aiMay") { Ai.forgetMay(); Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("ШІ знову питатиме"), L.t("Дозволи в усіх розмовах скинуто")]) }
        else if (key === "_site") {     // true: людина натиснула кнопку, false: лише зайшла на вкладку
            if (Shared.tab) { if (value) { prefs.beside = true; aiSide = ""; Wm.focus(Shared.tab) } }
            else if (value || !Shared.there) { Shared.visit(); save("_link", Shared.site) }
        }
        else if (key === "_link") { if (prefs.open) prefs.beside = true; aiSide = ""; Screens.run(["xdg-open", value]) }
        else if (key === "_testNote") Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("Тестове сповіщення"), L.t("Усе працює: ось так це виглядає")])
        else if (key === "_lockNow") { prefs.open = false; locker.lock() }
        else if (key === "_capture") { prefs.open = false; shutter.start() }
        else if (key === "_wallRandom") Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/wall.sh"), "--random"])
        else if (key === "_wallFolder") { prefs.open = false; Screens.folder(cfg.wallpaperDir || Thumbs.walls) }
        else if (key === "_widget") desk.toggle(value)
        else if (key === "_presetSave") {
            const data = {}
            for (const k of presetKeys) data[k] = cfg[k]
            cfg.presets = cfg.presets.concat({ name: L.t("Мій вигляд ") + Qt.formatDateTime(new Date(), "dd.MM HH:mm:ss"), data: JSON.parse(JSON.stringify(data)) })
            writer.restart()
        }
        else if (key === "_lookWear") wearLook(value)
        else if (key === "_lookBack") backLook()
        else if (key === "_presetLoad") { const d = cfg.presets[value].data; for (const k in d) if (d[k] !== undefined) cfg[k] = d[k]; writer.restart() }
        else if (key === "_presetDel") { cfg.presets = cfg.presets.filter((p, i) => i !== value); writer.restart() }
        else { if (key === "uiScale") { if (!cfg.uiScaleWas) cfg.uiScaleWas = cfg.uiScale; if (value === cfg.uiScaleWas) cfg.uiScaleWas = 0 }   // 15 секунд на підтвердження, див. ScaleAsk
            cfg[key] = value; if (key === "widgets") cfg.deskSize = [desk.width, desk.height]; else if (key === "lockWidgets") cfg.lockSize = [desk.width, desk.height]; if (key === "aiFree" && !value) cfg.aiRisky = false; writer.restart() }
        if (key === "widgets" || key === "_presetLoad") widgetStore.setText(JSON.stringify(cfg.widgets))
        if (key === "uiScale") { Screens.check(21); scaleAsk.again() }
        if (key === "holdSound" && value !== "off") Quickshell.execDetached(["pw-play", "--volume", String(cfg.uiVolume), Quickshell.shellPath("assets/sounds/hold-" + value + ".wav")])
        if (key === "uiScale") Screens.check(21)
        if (key === "spaceAnim") animWrite.restart()
        if (key === "notifTone") Quickshell.execDetached(["pw-play", Quickshell.shellPath("assets/tones/" + value + ".wav")])
    }
    Timer { id: shutter; interval: 700; onTriggered: snapper.start(false, "") }
    Timer { id: writer; interval: 300; onTriggered: file.writeAdapter() }
    // ── вигляд від спільноти: кольори, віджети, замок і шпалера разом. Свій лежить поруч, доки його не повернуть ──
    readonly property var lookKeys: ["color1", "color2", "background", "cardColor", "textColor", "radius", "cardRadius", "widgetSkin", "wallpaper", "matugen", "autoTheme", "themeDay", "themeNight", "widgets", "deskSize", "lockWidgets", "lockSize", "lockLook"]
    function lookSign() { return Qt.md5(WidgetSets.sign(cfg.widgets) + cfg.color1 + cfg.background + cfg.textColor) }
    function wearLook(l) {
        if (!cfg.lookBefore || lookSign() !== cfg.lookWorn) { const b = {}; for (const k of lookKeys) b[k] = cfg[k]; cfg.lookBefore = JSON.parse(JSON.stringify(b)) }
        prefs.blend(() => {
            cfg.autoTheme = false
            if (l.desk.length) { cfg.widgets = Shared.widgets(l.desk); cfg.deskSize = [1920, 1080] }
            if (l.lock) { cfg.lockWidgets = Shared.widgets(l.lock, true); cfg.lockSize = [1920, 1080]; cfg.lockLook = l.look ?? {} }
            if (l.radius !== undefined) cfg.radius = l.radius
            if (l.card !== undefined) cfg.cardRadius = l.card
            if (l.skin === "glass" || l.skin === "solid") cfg.widgetSkin = l.skin
            cfg.lookWorn = Qt.md5(WidgetSets.sign(cfg.widgets) + "#" + l.c[0] + "#f2" + l.c[1] + "#" + l.c[2])
            widgetStore.setText(JSON.stringify(cfg.widgets))
            if (l.path) cfg.wallpaper = l.path; else if (l.wall && Addons.walls === "on") cfg.wallpaper = Addons.wallDir + "/" + l.wall   // не через wall.sh: він і панель писали б файл одночасно
            applyTheme([l.name, l.c[1], l.c[2], l.c[0]], true)
        })
    }
    function backLook() {
        const b = JSON.parse(JSON.stringify(cfg.lookBefore)); if (!b) return
        prefs.blend(() => { for (const k in b) if (b[k] !== undefined) cfg[k] = b[k]
            cfg.lookBefore = null; cfg.lookWorn = ""; writer.stop(); file.writeAdapter(); widgetStore.setText(JSON.stringify(cfg.widgets)) })
        if (!b.matugen) { const hex = c => String(c).slice(-6); Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/apply.sh"), hex(b.color1), hex(b.color2), hex(b.background), hex(b.textColor)]) }
    }
    property string weatherAt: ""
    function applyTheme(t, auto) {
        writer.stop()
        const light = parseInt(t[1].slice(0, 2), 16) > 128
        if (cfg.autoTheme && !auto) { if (light) cfg.themeDay = t.slice(0, 4).join("|"); else cfg.themeNight = t.slice(0, 4).join("|") }
        cfg.color1 = "#" + t[3]; cfg.color2 = "#" + t[3]; cfg.matugen = false
        cfg.background = "#f2" + t[1]; cfg.textColor = "#" + t[2]
        cfg.cardColor = light ? "#14000000" : "#14ffffff"
        file.writeAdapter()
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/apply.sh"), t[3], t[3], t[1], t[2]])
    }
    Binding { target: Theme; property: "text"; value: cfg.textColor }
    Binding { target: Theme; property: "pick"; value: cfg.face }
    Binding { target: Theme; property: "glass"; value: cfg.islandFade }
    Binding { target: Load; property: "at"; value: cfg.loadAt / 100 }
    // віконце стола ШІ: вимикають і хрестиком, і кнопкою у вікні ШІ, тож настройка йде в обидва боки
    Binding { target: Ai; property: "pip"; value: cfg.aiPip }
    Connections { target: Ai; function onPipChanged() { if (cfg.aiPip !== Ai.pip) root.save("aiPip", Ai.pip) } }
    Binding { target: L; property: "lang"; value: cfg.lang }
    Binding { target: Sfx; property: "cfg"; value: root.theme }
    Binding { target: Favs; property: "cfg"; value: root.theme }
    Connections { target: Favs; function onSaved(list) { root.save("wallFavs", list) } }
    // ── звуки: відкрилось, закрилось, знімок, замок ──
    // меню, яке відкрив ШІ, не ховається від його ж дій; щойно людина наведе сама, поводиться як завжди
    property bool aiOpened: false
    readonly property bool aiOver: !!Ai.spot && Ai.spot.mon === bar.screen?.name && Ai.spot.x >= island.x && Ai.spot.x <= island.x + island.width && Ai.spot.y <= island.y + island.height
    function islandSpot(): string { return bar.screen.name + "|" + Math.round(island.x + island.width / 2) + "|" + Math.round(island.y + Math.min(20, island.height / 2)) }
    onAiOverChanged: if (!aiOver && open && !hover.hovered) closer.restart()
    Binding { target: Ai; property: "kept"; value: root.aiOpened && root.open }
    onOpenChanged: { aiOpened = open && (Ai.hand || Date.now() - Ai.handAt < 1500); Sfx.panel(open); if (open) { aiSide = ""; aiBack = ""; toolsKit.reread() } }
    Connections { target: prefs; function onOpenChanged() { if (prefs.open) root.open = false; Sfx.panel(prefs.open) } }
    Connections { target: launcher; function onOpenChanged() { Sfx.panel(launcher.open) } }
    Connections { target: clips; function onOpenChanged() { Sfx.panel(clips.open) } }
    Connections { target: picker; function onOpenChanged() { Sfx.panel(picker.open) } }
    Connections { target: powers; function onOpenChanged() { Sfx.panel(powers.open) } }
    Connections { target: snapper; function onUpChanged() { if (snapper.up) Sfx.panel(true) } function onMadeChanged() { if (snapper.made) Sfx.play("shot") } }
    Connections { target: deskMenu; function onOpenChanged() { Sfx.panel(deskMenu.open) } }
    Connections { target: desk; function onEditChanged() { Sfx.panel(desk.edit) } }
    Connections { target: locker; function onLockedChanged() { Sfx.play(locker.locked ? "lock" : "unlock"); if (locker.locked) { Ai.hangup(""); dash.hushVoice(); aiSide = ""; aiBack = "" } } }
    Connections { target: dash; function onTabChanged() { if (root.open) Sfx.pick() } }
    // відповідь дописалась, поки меню закрите
    // на якому моніторі витягнуто бічне вікно ШІ; aiBack — куди його вернути після знімка екрана
    property string aiSide: ""
    property string aiBack: ""
    onAiSideChanged: if (aiSide) aiBack = ""
    readonly property bool aiSided: cfg.aiPlace === "side" || cfg.aiPlace === "both"
    onAiSidedChanged: if (!aiSided) { aiSide = ""; aiBack = "" }
    // монітор від'єднали: інакше чат лічився б відкритим там, де його вже нема
    readonly property string aiSpots: Screens.all.map(o => o.name).join("|")
    onAiSpotsChanged: { const l = aiSpots.split("|"); if (l.indexOf(aiSide) < 0) aiSide = ""; if (l.indexOf(aiBack) < 0) aiBack = "" }
    // «Без ШІ» посеред розмови: замовкає й перестає слухати
    readonly property bool aiOff: cfg.aiPlace === "off"
    onAiOffChanged: if (aiOff && file.loaded) { Ai.stop(); dash.hushVoice() }
    function sideChat() { aiSide = aiSide || !aiSided ? "" : (Screens.many ? Wm.focusedMonitor?.name ?? "" : Screens.home.name); if (aiSide) open = false }
    IpcHandler { target: "looks"; function get(id: string): void { prefs.openLooks(3); Shared.bring(id) } }
    IpcHandler { target: "aiside"; function toggle(): void { root.sideChat() } }
    Connections {
        target: Ai
        function onHide() {
            if (root.aiSide) { const m = root.aiSide; Ai.hid = true; root.aiSide = ""; root.aiBack = m }
            else if (root.open && !root.aiOpened) { Ai.hid = true; root.open = false }
        }
        function onShow() { if (root.aiBack && root.aiSided) root.aiSide = root.aiBack; else if (MenuKit.shown(cfg, 9)) { dash.tab = 9; root.open = true } }
        function onAnswered() { if (!root.aiOff && !root.open && !root.aiSide && !Ai.spoken) capsule.flash("spark", L.t("ШІ відповів"), "") }
        function onVoiceState(t) { if (!root.aiSide) capsule.flash("mic", t, "") }
    }
    // оновлення перезапускає панель, тож має знати, коли не заважає
    Binding { target: Updates; property: "cfg"; value: root.theme }
    UpdateCard { id: updCard; cfg: root.theme; may: Updates.quiet && !root.booting }
    Binding { target: Updates; property: "calm"; value: !root.locked && !toolsKit.recording }
    Binding { target: Updates; property: "quiet"; value: Updates.calm && !root.open && !root.aiSide && !prefs.open && !snapper.up && !desk.edit && !launcher.open && !capsule.timing && !ToplevelManager.activeToplevel?.fullscreen }
    Binding { target: Theme; property: "bg"; value: "#" + cfg.background.slice(-6) }

    // віджети мають власний файл і пишуться одразу
    FileView { id: starter; path: Quickshell.shellPath("widgets.example.json"); blockLoading: true; printErrors: false }
    Timer { id: first; interval: 200; onTriggered: file.reload() }
    // чи ставити клавіші вікон, як у Driftline; читає driftline.lua
    FileView { id: baseKeys; path: Quickshell.shellPath("base.lua"); blockLoading: true; printErrors: false }
    FileView { id: chosen; path: Quickshell.shellPath("first.json"); blockLoading: true; printErrors: false }
    Process {
        id: place
        command: ["python3", Quickshell.shellPath("scripts/place.py")]
        stdout: StdioCollector { onStreamFinished: try { root.save("_place", JSON.parse(text)) } catch (e) {} }
    }
    // історія буфера: збираємо самі, бо в чужому конфігу цього може не бути
    Process { running: true; command: ["setpriv", "--pdeathsig", "TERM", "bash", Quickshell.shellPath("scripts/clip.sh")] }
    // файл змінився: якщо це наш власний запис, перечитувати нічого
    FileView { id: peek; path: Quickshell.shellPath("settings.json"); printErrors: false; onLoaded: if (text() !== file.text()) prefs.blend(() => file.reload()) }
    FileView { id: widgetStore; path: Quickshell.shellPath("widgets.json"); blockLoading: true; printErrors: false }
    // перехід між столами: пишемо anim.lua і даємо Hyprland перечитати налаштування
    FileView { id: animLua; path: Quickshell.shellPath("anim.lua"); printErrors: false; onSaved: Quickshell.execDetached(["hyprctl", "reload"]) }
    Timer { id: animWrite; interval: 500; onTriggered: animLua.setText(Spaces.lua(cfg.spaceAnim)) }
    FileView {
        id: file
        path: Quickshell.shellPath("settings.json")
        watchChanges: true
        onFileChanged: if (read) peek.reload(); else reload()
        property bool read: false
        onSaved: if (paint.running) { paint.stop(); paint.triggered() }
        // перший запуск: файлу ще немає, пишемо типові налаштування й кілька віджетів
        onLoadFailed: e => {
            if (e !== FileViewError.FileNotFound) return
            root.fresh = true
            cfg.deskSize = [1920, 1080]; try { cfg.widgets = JSON.parse(starter.text()); widgetStore.setText(starter.text()) } catch (x) {}
            cfg.wallpaper = Quickshell.shellPath("walls/drift.jpg")
            cfg.color1 = "#d3b0ff"; cfg.color2 = "#d3b0ff"; cfg.background = "#f2140f24"; cfg.textColor = "#f1eafc"
            // мова системи й місто з часового поясу; ноутбук після сну питає пароль
            cfg.lang = ({ uk: "uk", de: "de", es: "es", pl: "pl" })[Qt.locale().name.slice(0, 2)] ?? "en"
            cfg.lockSleep = true
            // що людина вибрала в установнику
            try { const f = JSON.parse(chosen.text()); for (const k of ["lang", "panelScreen", "others", "uiScale"]) if (f[k] !== undefined) cfg[k] = f[k] } catch (x) {}
            writeAdapter(); first.start(); place.running = true
            if (!baseKeys.text()) baseKeys.setText("return true\n")
        }
        onLoaded: {
            read = true
            if (!cfg.aiTab) { cfg.aiPlace = "off"; cfg.aiTab = true; Qt.callLater(() => writer.restart()) }
            root.begin(); Qt.callLater(root.turnTheme)
            try { const l = JSON.parse(widgetStore.text()); if (Array.isArray(l) && JSON.stringify(l) !== JSON.stringify(cfg.widgets)) cfg.widgets = l } catch (e) {}
            if (!cfg.notifPos) cfg.notifPos = cfg.notifLeft ? "left" : "right"
            const at = cfg.lat + "," + cfg.lon
            if (at !== root.weatherAt) { root.weatherAt = at; weather.running = true }
        }
        JsonAdapter {
            id: cfg
            property string color1: "#33e0ff"
            property string color2: "#b56bff"
            property string background: "#f2141722"
            property string cardColor: "#14ffffff"
            property string textColor: "#ffffff"
            property int radius: 28
            property int cardRadius: 16
            property int animationMs: 450
            property real overshoot: 1.1
            property string font: "Sans Serif"
            property var columns: ["media", "system", "controls", "status"]
            property int workspaces: 6
            property string vizStyle: "bars"
            property real vizSmooth: 0.6
            property bool weekNumbers: false
            property bool weekends: true
            property bool weatherAnim: true
            property string power: "mid"    // скільки рухів: low, mid, high
            property bool calmLoad: true
            property bool gameMode: true
            property string gameWhen: "game"    // коли вмикається: game, full, any, hand
            property var gameApps: []       // програми, які людина сама назвала іграми
            property bool gameStill: true
            property bool gameWins: true
            property bool gameDesk: true
            property bool gameWave: true
            property bool gameBlur: false
            property bool gameSpaces: true  // переходи між столами без анімації
            property bool gameLayers: true  // меню й вікна панелі без анімації
            property bool gameSounds: false // мовчать звуки панелі
            property bool gameWalls: true   // шпалера сама не міняється
            property bool gameCalls: false
            property bool gameSum: true
            property real gameFade: 0.3
            property string gameSpot: "tl"
            property int gameSize: 12
            property string gameShow: "all"
            property bool gameClock: false
            property int loadAt: 75
            property real islandFade: 0.28
            property bool gameQuiet: true
            property bool gameStats: false
            property var lookBefore: null   // свій вигляд до вигляду спільноти
            property string lookWorn: ""    // відбиток вигляду, який приміряли
            property var spaceAnim: ({})
            property bool newYear: true
            property int nySeen: 0          // рік, з яким уже привітали
            property string nyStay: "day"   // скільки стоїть святковий стіл: 1h, 3h, day, keep
            property real nyFrom: 0         // відколи рахувати години
            property string nyPlan: ""      // відповідь, чи вітати: yes, mute, no
            property int nyPlanYear: 0      // і на який рік вона
            property int nyAsked: 0         // коли востаннє питали
            property bool nyMusic: false    // «Щедрик» грає далі
            property var nyBefore: null     // свій вигляд, поки стоїть святковий
            property int uiScale: 100
            property int uiScaleWas: 0      // попередній розмір, поки новий не підтвердили
            property string panelScreen: ""
            property string others: "all"
            property string wallAnim: "circle"
            property int wallAnimMs: 900
            property string wallFrom: "cursor"
            property int wallEvery: 0
            property string intro: "tide"
            property string city: "Київ"
            property real lat: 50.45
            property real lon: 30.52
            property int nightTemp: 4500
            property string wallpaper: ""
            property bool matugen: false
            property string matugenMode: "dark"
            property string matugenStyle: "vivid"
            property string matugenPick: ""     // вибраний колір і шпалера, для якої його вибрали
            property string matugenFor: ""
            property bool autoTheme: false
            property string autoPhase: ""
            property string themeDay: "Latte|eff1f5|4c4f69|8839ef"
            property string themeNight: "matugen"
            property string sun: ""
            property bool privacy: true
            property string wallpaperDir: ""
            property var wallFavs: []
            property var eqGains: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
            property string eqPreset: "Рівно"
            property real eqBass: 5
            property bool dnd: false
            property bool notifSound: true
            property string notifTone: "notify"
            property string voiceLang: "auto"
            property bool notifKeep: true
            property bool recMic: false
            property bool recSound: true
            property int recFps: 60
            property bool launcherFiles: true
            property bool launcherWeb: true
            property string notifPos: ""
            property string islandColor: "black"
            property bool islandDate: false
            property bool islandWeather: true
            property bool islandSpaces: true
            property bool evCall: true
            property bool evCast: true
            property string holdSound: "rise"
            property string face: ""
            property string aiEdge: "left"    // край і висота краплі ШІ
            property real aiSpot: 0.3
            property bool evUsb: true
            property bool evPower: true
            property bool evBt: true
            property bool evScreen: true
            property bool evAudio: true
            property bool evNet: true
            property bool evCaps: true
            property bool evTrack: false
            property bool evCopy: false
            property string lockWall: ""
            property string nick: ""
            property string tag: ""
            property string avatar: ""
            property real lockBlur: 0.8
            property string islandPos: "center"
            property string progressStyle: "bar"
            property bool notifLeft: false
            property int notifSec: 6
            property bool launcherGrid: false
            property int launcherWidth: 520
            property bool osd: true
            property bool osdTop: false
            property int lockMin: 0
            property int screenMin: 0
            property int sleepMin: 0
            property bool lockSleep: false
            property var widgets: []
            property var lockWidgets: []
            property var deskSize: []           // для якого екрана розставлено віджети
            property var lockSize: []
            property bool lockClock: true
            property var lockLook: ({})
            property real lockDim: 1
            property string lockPass: "shapes"
            property var presets: []
            property var deskBefore: null    // своя розкладка до готового вигляду
            property var lockBefore: null
            property bool deskMenu: true
            property bool dockOn: true
            property var dockApps: ["code", "firefox", "spotify", "org.telegram.desktop", "steam"]
            property string dockPos: "bottom"
            property bool dockAlways: false
            property int dockSize: 28
            property real dockZoom: 0.25
            property real dockOpacity: 1
            property int dockRadius: 18
            property bool dockDots: true
            property bool dockShowRunning: true
            property bool dockTips: true
            property bool dockBlur: true
            property int dockDelay: 450
            property int dockGap: 6
            property int dockSpacing: 12
            property bool dockShadow: true
            property bool dockBounce: true
            property bool dockTray: true
            property string lang: "en"
            property bool uiSounds: true
            property bool uiKeys: true
            property real uiVolume: 0.4
            property bool updCheck: true
            property bool autoUpdate: false
            property string cursorLook: "bibata"
            property string widgetSkin: "glass"
            property real widgetFill: 0.5      // густина скляних карток
            property int cursorSize: 24
            property int cursorHide: 0
            property bool cursorTyping: false
            property string aiCursorShape: "arrow"
            property string aiCursorColor: "auto"
            property real aiCursorSize: 1
            property bool aiCursorName: true
            property bool aiPip: false          // віконце з видом на стіл ШІ
            property int aiPipSize: 720
            property bool aiFree: false         // ШІ ніколи не питає дозволу
            property bool aiRisky: false        // навіть про небезпечне
            property bool aiNarrate: true
            property bool aiWake: false         // відгукується на «Дріфті»: мікрофон увімкнено постійно
            property string aiTone: "Kore"
            property string aiToneOpen: "coral"
            property string aiToneHere: "tetiana"
            property bool driftTerm: false
            property string aiPlace: "both"     // де живе ШІ: "island" у меню острова, "side" збоку екрана, "both", "off"
            property bool aiTab: true           // так вимикали ШІ до 1.5.2; лишилось, щоб перенести вибір
            property var menuOrder: [0, 1, 2, 3, 8, 9, 4]   // порядок вкладок меню, див. MenuKit
            property int noteSize: 15       // розмір тексту в нотатках
            property var menuHide: []
        }
    }
    Trim { cfg: root.theme; ready: once.seen; onUndo: root.save("driftTerm", false); onCursorUndo: id => root.save("cursorLook", id) }

    Process {
        id: stats
        // розкладку питаємо лише спершу, далі її каже Hyprland
        command: ["bash", Quickshell.shellPath("scripts/stats.sh"), "quick"].concat(root.layout === "?" ? ["layout"] : [])
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                if (l.length < 7) return
                const num = s => s.trim().split(/\s+/).map(Number)
                const c = num(l[0].slice(3)).slice(0, 8), mem = num(l[1]), df = num(l[2]), n = l[3].split(" ")
                const total = c.reduce((a, b) => a + b, 0), idle = c[3] + c[4]
                const t = Date.now(), rawGpu = Number(l[4])
                const now = { total: total, idle: idle, rx: Number(n[0]), tx: Number(n[1]), gpu: rawGpu, t: t, iface: n[2] }
                // заміри часті, а показуємо середнє приблизно за секунду: живо, але без тремтіння
                const last = root.trail[root.trail.length - 1]
                const trail = last?.iface === now.iface ? root.trail.concat(now) : [now]
                while (trail.length > 2 && t - trail[1].t >= 900) trail.shift()
                root.trail = trail
                root.gotAll = now.rx; root.gaveAll = now.tx
                const p = trail[0]
                if (p !== now) {
                    root.cpu = Math.max(0, Math.min(1, 1 - (idle - p.idle) / Math.max(1, total - p.total)))
                    const sec = Math.max(0.05, (t - p.t) / 1000)
                    root.down = Math.max(0, (now.rx - p.rx) / sec / 1e6)
                    root.up = Math.max(0, (now.tx - p.tx) / sec / 1e6)
                } else {
                    root.down = 0
                    root.up = 0
                }
                root.net = n[2] === "none" ? L.t("офлайн") : n[2].startsWith("w") ? "Wi-Fi" : "LAN"
                root.ram = Math.max(0, Math.min(1, 1 - mem[1] / Math.max(1, mem[0])))
                root.ramText = ((mem[0] - mem[1]) / 1048576).toFixed(1) + L.t(" ГБ")
                root.disk = Math.max(0, Math.min(1, df[0] / Math.max(1, df[1])))
                root.diskText = Math.round(df[0] / 1048576) + L.t(" ГБ")
                const gpus = trail.filter(o => o.gpu >= 0)
                root.gpuOn = rawGpu >= 0
                root.gpu = root.gpuOn ? Math.max(0, Math.min(1, gpus.reduce((a, o) => a + o.gpu, 0) / gpus.length / 100)) : 0
                root.cpuTemp = Number(l[5]) / 1000
                root.gpuTemp = Number(l[6]) / 1000
                if (root.layout === "?") root.layout = l[7] || "?"
                root.measured()
                // Load чекає три заміри поспіль, тож годуємо його раз на дві секунди, а не щоразу
                if (!root.booting && t - root.loadFed >= 2000) { root.loadFed = t; Load.feed(root.cpu, root.gpu) }
            }
        }
    }
    readonly property bool metricWidgets: !root.covered && (root.theme.widgets.concat(root.theme.lockWidgets).some(o => ["cpu", "gpu", "ram", "disk", "temp", "net", "system"].indexOf(o.type) >= 0))
    readonly property int statsInterval: root.booting ? 1000 : Game.on && cfg.gameStats ? 2000 : root.covered ? 8000 : root.locked ? 1000
        : Load.heavy && !root.open ? 1500 : root.open ? 250 : root.metricWidgets && !Screens.hidden ? 1000 : 2500
    Timer { interval: root.statsInterval; running: true; repeat: true; triggeredOnStart: true; onTriggered: stats.running = true }
    Binding { target: Load; property: "on"; value: cfg.calmLoad && cfg.power === "mid" }
    Binding { target: Load; property: "level"; value: ["low", "high"].indexOf(cfg.power) >= 0 ? cfg.power : "mid" }
    Binding { target: Game; property: "cfg"; value: root.theme }
    Binding { target: Calls; property: "cfg"; value: root.theme }
    Binding { target: Screens; property: "cfg"; value: root.theme }
    Binding { target: Screens; property: "locked"; value: root.locked }
    Binding { target: Screens; property: "loaded"; value: file.loaded }
    // після оновлення update.sh ще має побачити, що панель жива
    Binding { target: Screens; property: "may"; value: file.loaded && once.seen && !root.locked && !toolsKit.recording && !Updates.busy && !writer.running && !desk.edit }
    IpcHandler { target: "load"; function heavy(): bool { return Load.heavy } }
    // вручну з клавіші: ігровий режим і скільки рухів
    IpcHandler {
        target: "game"
        function toggle(): void { if (!cfg.gameMode) root.save("gameMode", true); Game.hand = !Game.hand; capsule.flash("tune", L.t("Ігровий режим"), L.t(Game.hand ? "увімкнено" : "вимкнено")) }
        function on(): bool { return Game.on }
    }
    Api { s: root; cfg: root.theme }
    Timer { interval: 1000; repeat: true; running: root.open && !!root.player?.isPlaying; onTriggered: root.player.positionChanged() }

    Process {
        id: upd
        running: true
        command: ["bash", Quickshell.shellPath("install.sh"), "--count"]
        stdout: StdioCollector { onStreamFinished: root.updates = text.trim() }
    }
    Process {
        id: weather
        command: ["curl", "-sf", "--max-time", "10", "https://api.open-meteo.com/v1/forecast?latitude=" + cfg.lat + "&longitude=" + cfg.lon + "&current=temperature_2m,apparent_temperature,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&forecast_hours=8&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&forecast_days=6&timezone=auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                // мережі ще немає (вхід у сеанс): питаємо знову за хвилину, а не за пів години
                let w = null
                try { w = JSON.parse(text) } catch (e) {}
                if (!w?.current) { again.restart(); return }
                root.wx = w
                const sun = w.daily?.sunrise?.[0] ? w.daily.sunrise[0].slice(11, 16) + "-" + w.daily.sunset[0].slice(11, 16) : ""
                if (/^\d\d:\d\d-\d\d:\d\d$/.test(sun) && sun !== cfg.sun) { cfg.sun = sun; writer.restart() }
                root.temp = Math.round(root.wx.current.temperature_2m) + "°C"
            }
        }
    }
    Timer { id: again; interval: 60000; onTriggered: weather.running = true }
    Timer { interval: 1800000; running: true; repeat: true; onTriggered: { weather.running = true; upd.running = true } }
    Process { running: root.night; command: ["bash", Quickshell.shellPath("scripts/night.sh"), String(cfg.nightTemp)] }

    PanelWindow {
        screen: Screens.seat
        anchors { top: true; left: true; right: true }
        implicitHeight: 720
        // поки ШІ відповідає, меню тримає клавіатуру лише до першого клацу повз нього: тоді людина працює в іншому вікні,
        // а відповідь дописується. Назад силою не забираємо, вистачить клацнути в меню
        property bool loose: false
        HyprlandFocusGrab { windows: [bar]; active: Wm.hypr && root.open && Ai.busy && !bar.loose; onCleared: if (root.open && Ai.busy) bar.loose = true }
        Connections { target: root; function onOpenChanged() { bar.loose = false } }
        WlrLayershell.keyboardFocus: !root.open ? WlrKeyboardFocus.None : loose || !Wm.hypr && Ai.busy ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive
        exclusiveZone: Screens.many ? Screens.over : 50
        // монітор, на якому стояв острів, від'єднали: вікно закрилось разом із ним, відкриваємо знову
        id: bar
        onVisibleChanged: if (!visible) revive.restart()
        color: "transparent"
        // саме місце острова, а не Region { item }: той рахує й зсув під час заставки, і потім острів не бачив би мишу, доки не змінить розмір
        mask: Region { x: island.x; y: island.y; width: island.width; height: island.height; Region { item: timeBubble } }

        // повноекранне вікно закриває острів. Прийшло сповіщення: острів виїжджає поверх нього, а коли крапля повернулась, ховається.
        // Просто розгорнуте вікно (maximized) острова не закриває, тож там усе як завжди
        readonly property bool deep: root.covered && (Screens.spaceOf(Screens.seat)?.toplevels.values.some(t => t.wayland?.fullscreen) ?? false)
        readonly property bool called: deep && !root.booting && !root.locked && (toasts.needsIsland || Calls.ring && cfg.evCall && !root.dnd || root.open || raised && hover.hovered)
        property bool raised: false
        property real lift: 0
        WlrLayershell.layer: raised ? WlrLayer.Overlay : WlrLayer.Top
        onDeepChanged: { if (deep) { if (!called) sunk.restart() } else { sunk.stop(); tuck.stop(); emerge.stop(); lift = 0; raised = false } }
        onCalledChanged: {
            if (called) {
                sunk.stop(); tuck.stop()
                // закрите вікно Hyprland не малює, і шар на ходу воно не змінить: відкриваємо наново, вже зверху
                if (!raised) { lift = -110; raised = true; bar.visible = false; Qt.callLater(() => bar.visible = true) }
                emerge.restart()
            }
            else if (deep) { emerge.stop(); tuck.restart() }
        }
        // за краєм екрана чекає ще до сповіщення, щоб не блимнути на старому місці
        Timer { id: sunk; interval: 500; onTriggered: bar.lift = -110 }
        SequentialAnimation { id: emerge; PauseAnimation { duration: bar.lift < 0 ? 60 : 0 } NumberAnimation { target: bar; property: "lift"; to: 0; duration: 520; easing.type: Load.back; easing.overshoot: 1.2 } }
        SequentialAnimation {
            id: tuck
            PauseAnimation { duration: 700 }
            NumberAnimation { target: bar; property: "lift"; to: -110; duration: 360; easing.type: Easing.InCubic }
            ScriptAction { script: bar.raised = false }
        }

        // як у iPhone: поки йде активність, час і дата лишаються поруч
        Rectangle {
            id: timeBubble
            property real k: capsule.act && !root.open ? 1 : 0
            // чекає, поки острів стиснеться, і лише тоді м'яко виїжджає
            Behavior on k { SequentialAnimation {
                PauseAnimation { duration: root.open ? 0 : cfg.animationMs * 0.75 * Load.k }
                NumberAnimation { duration: root.open ? 140 : 620; easing.type: root.open ? Easing.OutCubic : Easing.OutBack; easing.overshoot: 1.3 }
            } }
            x: cfg.islandPos === "left" ? island.x + island.width - width - 12 + (width + 20) * k : island.x + 12 - (width + 20) * k
            y: island.y + bar.lift; height: island.height; radius: height / 2; color: root.skin
            width: stamp.width + 32
            opacity: Math.max(0, Math.min(1, k)); visible: opacity > 0
            scale: (0.6 + 0.4 * k) * (bubbleArea.pressed ? 0.92 : bubbleArea.containsMouse ? 1.07 : 1)
            Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
            MouseArea { id: bubbleArea; anchors.fill: parent; hoverEnabled: true; onClicked: { dash.tab = 1; root.open = true } }
            Column {
                id: stamp
                anchors.centerIn: parent
                T { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(root.now, "HH:mm"); font { pixelSize: 17; bold: true } }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: L.loc.toString(root.now, "ddd, d MMM"); font.pixelSize: 11; opacity: 0.6 }
            }
        }

        Rectangle {
            id: island
            focus: true
            readonly property bool aiWorking: Ai.busy && !Ai.asking && !root.open
            property real aiK: aiWorking ? 1 : 0
            readonly property int aiDeskRoom: Ai.space > 0 ? 36 : 0      // місце під значок стола ШІ
            Behavior on aiK { NumberAnimation { duration: 360 * Load.k; easing.type: Load.back; easing.overshoot: 1.2 } }
            // "ковток", коли крапля повертається
            transform: [
                Scale { id: belly; origin.x: island.width / 2; origin.y: 0 },
                Translate { y: bar.lift },
                Translate {
                    y: root.booting ? -110 : 0
                    Behavior on y { SequentialAnimation { NumberAnimation { duration: root.booting ? 1 : 850; easing.type: Load.back; easing.overshoot: 1.5 } ScriptAction { script: if (!root.booting) gulp.restart() } } }
                }
            ]
            SequentialAnimation {
                id: gulp
                ParallelAnimation {
                    NumberAnimation { target: belly; property: "xScale"; to: 1.07; duration: 110; easing.type: Easing.OutQuad }
                    NumberAnimation { target: belly; property: "yScale"; to: 1.16; duration: 110; easing.type: Easing.OutQuad }
                }
                ParallelAnimation {
                    NumberAnimation { target: belly; property: "xScale"; to: 1; duration: 420; easing.type: Easing.OutElastic }
                    NumberAnimation { target: belly; property: "yScale"; to: 1; duration: 420; easing.type: Easing.OutElastic }
                }
            }
            Keys.onEscapePressed: { if (dash.typing) island.forceActiveFocus(); else if (dash.tab !== dash.first) dash.tab = dash.first; else root.open = false }
            Connections { target: root; function onOpenChanged() { closer.stop(); if (root.open) { island.forceActiveFocus(); if (dash.tab === 3) root.unread = 0 } else dash.shots = false } }
            Connections { target: dash; function onTabChanged() { island.forceActiveFocus(); if (dash.tab === 3) root.unread = 0 } }
            // 0 зліва, 0.5 центр, 1 справа; переїжджає плавно
            property real at: cfg.islandPos === "left" ? 0 : cfg.islandPos === "right" ? 1 : 0.5
            Behavior on at { NumberAnimation { duration: 600 * Load.k; easing.type: Load.back; easing.overshoot: 0.8 } }
            x: 12 + (parent.width - width - 24) * at
            y: 6
            width: root.open ? dash.implicitWidth + 28 : capsule.implicitWidth + 32 + (58 + aiDeskRoom) * aiK
            height: root.open ? dash.implicitHeight + 28 : capsule.height + 4
            radius: root.open ? 46 : Math.min(28, (capsule.height + 4) / 2)
            Behavior on width { NumberAnimation { duration: cfg.animationMs * Load.k; easing.type: Load.back; easing.overshoot: cfg.overshoot * 0.4 } }
            Behavior on height { NumberAnimation { duration: cfg.animationMs * Load.k; easing.type: Load.back; easing.overshoot: cfg.overshoot * 0.4 } }
            Behavior on radius { NumberAnimation { duration: cfg.animationMs * Load.k } }
            color: root.skin
            Behavior on color { ColorAnimation { duration: 300 * Load.k } }
            scale: !root.open && hover.hovered && !capsule.peek ? 1.04 : 1
            Behavior on scale { NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } }

            HoverHandler { id: hover; onHoveredChanged: { if (hovered) { closer.stop(); if (!Ai.hand) root.aiOpened = false } else closer.restart() } }
            Timer { id: closer; interval: 900; onTriggered: if (!dash.typing && !root.aiOpened && !root.aiOver) root.open = false }
            WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => root.setVolume(root.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05)) }

            ClippingRectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                opacity: island.aiK
                visible: opacity > 0
                enabled: false
                // дві плями світла. Малюємо їх раз, а далі лише рухаємо: перемальовувати щокадру дорого
                Item {
                    id: aiFlow
                    anchors.fill: parent
                    property real phase: 0
                    readonly property color accent: cfg.color1
                    readonly property real coolHue: ((accent.hslHue < 0 ? 0.62 : accent.hslHue) + 0.12) % 1
                    readonly property real warmHue: ((accent.hslHue < 0 ? 0.92 : accent.hslHue) + 0.76) % 1
                    readonly property real t: phase * Math.PI * 2
                    component Glow: Canvas {
                        property real hue
                        readonly property color tone: Qt.hsla(hue, Math.min(0.82, Math.max(0.5, aiFlow.accent.hslSaturation)), Theme.light ? 0.55 : 0.27, Theme.light ? 0.32 : 0.68)
                        width: 260; height: 260
                        onToneChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d"), g = c.createRadialGradient(130, 130, 0, 130, 130, 130)
                            c.clearRect(0, 0, 260, 260)
                            g.addColorStop(0, tone); g.addColorStop(0.44, Qt.alpha(tone, tone.a * 0.66)); g.addColorStop(1, Qt.alpha(tone, 0))
                            c.fillStyle = g; c.fillRect(0, 0, 260, 260)
                        }
                    }
                    Glow { hue: aiFlow.coolHue; x: aiFlow.width * (0.34 + Math.sin(aiFlow.t) * 0.24) - 130; y: aiFlow.height * (0.36 + Math.cos(aiFlow.t) * 0.24) - 130 }
                    Glow { hue: aiFlow.warmHue; x: aiFlow.width * (0.68 + Math.cos(aiFlow.t + 1.1) * 0.25) - 130; y: aiFlow.height * (0.66 + Math.sin(aiFlow.t) * 0.2) - 130 }
                    NumberAnimation on phase { running: island.aiWorking; from: 0; to: 1; duration: 6500; loops: Animation.Infinite }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                clip: true
                MouseArea { anchors.fill: parent; onClicked: root.open = !root.open }

                Capsule {
                    id: capsule
                    cfg: root.theme
                    s: root
                    hovered: hover.hovered && !root.open
                    y: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: -(29 + island.aiDeskRoom / 2) * island.aiK
                    opacity: root.open ? 0 : 1
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: root.open ? 60 : 220 } }
                    Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 360 * Load.k; easing.type: Easing.OutCubic } }
                }

                Item {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 46 + island.aiDeskRoom; height: 24
                    opacity: island.aiK
                    scale: island.aiK
                    transformOrigin: Item.Right
                    visible: opacity > 0
                    Rectangle {
                        width: 7; height: 7; radius: 3.5
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        color: "#89a8ff"
                        SequentialAnimation on opacity {
                            running: island.aiWorking
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                        }
                    }
                    // ШІ працює на своєму столі: який саме
                    Row {
                        visible: Ai.space > 0
                        anchors { right: parent.right; rightMargin: 31; verticalCenter: parent.verticalCenter }
                        spacing: 3
                        Icon { anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: "desk"; tint: cfg.color1 }
                        T { anchors.verticalCenter: parent.verticalCenter; text: Ai.space; font { pixelSize: 13; bold: true } }
                    }
                    Icon {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: 24; height: 24
                        name: Ai.by || "spark"
                        tint: ({
                            openai: "#d8e7e0",
                            claude: "#ef9b73",
                            gemini: "#a6b8ff",
                            ollama: "#f1f3f5"
                        })[Ai.by] ?? "#e7ecff"
                        solid: Ai.by === "gemini"
                    }
                }

                Dash {
                    id: dash
                    Component.onCompleted: if (dash.timerRequested) dash.timerRequested.connect(m => capsule.startTimer(m))
                    cfg: root.theme
                    s: root
                    h: widgetData
                    x: 14; y: 14
                    opacity: root.open ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 280 * Load.k } }
                }
            }
        }
    }

    Timer { id: revive; interval: 200; onTriggered: bar.visible = true }
    // ── решта моніторів ──
    // місце під острів тримає окреме вікно: інакше програми стрибали б, коли меню переходить на інший монітор
    Variants {
        model: Screens.many ? Screens.all : []
        PanelWindow { required property var modelData; screen: modelData; anchors { top: true; left: true; right: true } implicitHeight: 1; exclusiveZone: 50; color: "transparent"; mask: Region {} WlrLayershell.layer: WlrLayer.Bottom }
    }
    Variants {
        model: Screens.many ? Screens.all : []
        MiniIsland { required property var modelData; screen: modelData; cfg: root.theme; s: root; onCalled: tab => { root.open = false; Screens.sit(modelData.name); dash.tab = tab; root.open = true } }
    }
    Variants {
        model: Screens.many ? Screens.others : []
        Dock { required property var modelData; screen: modelData; second: true; wait: root.booting; cfg: root.theme; skin: root.skin; onSettingsRequested: prefs.openPage(15) }
    }
    Variants {
        model: Screens.many && cfg.others === "all" ? Screens.others : []
        MirrorDesk { required property var modelData; screen: modelData; cfg: root.theme; s: root; h: widgetData; hush: desk.edit; onChanged: l => root.save("widgets", l); onMenu: (x, y, d) => deskMenu.show(x, y, d, modelData) }
    }

    Pipette { id: pipette; cfg: root.theme; tools: toolsKit }
    Variants {
        model: root.aiSided ? (Screens.many ? Screens.all : [Screens.home]) : []
        AiDrawer { required property var modelData; host: dash.chat; screen: modelData; cfg: root.theme; s: root; may: !root.booting && !root.locked && !desk.edit && !(Screens.spaceOf(modelData)?.hasFullscreen ?? false) }
    }
    Settings { id: prefs; cfg: root.theme; onPicked: t => root.applyTheme(t); onChanged: (k, v) => root.save(k, v) }
    Wallpaper { id: wall; place: Screens.home; quick: picker.landing; source: cfg.wallpaper; cfg: root.theme; wait: root.booting }
    Variants { model: Screens.others; Wallpaper { required property var modelData; place: modelData; quick: picker.landing; source: cfg.wallpaper; cfg: root.theme } }
    Timer { interval: Math.max(1, cfg.wallEvery) * 60000; repeat: true; running: cfg.wallEvery > 0 && !root.locked && !(Game.on && cfg.gameWalls) && !cfg.nyBefore?.now; onTriggered: root.save("_wallRandom", true) }
    // мініатюри шпалер готуються заздалегідь, після запуску
    Timer { interval: 5000; running: true; onTriggered: Thumbs.warm(cfg.wallpaperDir || Thumbs.walls) }
    Picker { id: picker; cfg: root.theme; desk: wall.shown; onChanged: (k, v) => root.save(k, v) }
    ScaleAsk { id: scaleAsk; cfg: root.theme; ready: file.loaded && !root.booting && !root.locked; onKeep: { cfg.uiScaleWas = 0; writer.restart() } onBack: root.save("uiScale", cfg.uiScaleWas) }
    Dock { id: dockPanel; near: root.islandOver; under: capsule.height + 10; screen: Screens.home; wait: root.booting; cfg: root.theme; skin: root.skin; onSettingsRequested: prefs.openPage(15); onTrayRequested: trayPanel.toggle() }
    Tray { id: trayPanel; screen: Screens.home; dock: dockPanel; cfg: root.theme; skin: root.skin }
    Launcher { id: launcher; cfg: root.settings; opts: root.theme }
    Clipboard { id: clips; cfg: root.settings; onCopied: capsule.flash("clip", L.t("Скопійовано"), "✓") }
    Polkit { cfg: root.theme }
    Capture { id: snapper; cfg: root.theme; locker: locker; tools: toolsKit; onChanged: (k, v) => root.save(k, v) }
    Lock { id: locker; cfg: root.theme; s: root; h: widgetData }
    // анімація при запуску, після неї вікно знищується
    AiCursor { cfg: root.theme }
    AiPip { cfg: root.theme; size: cfg.aiPipSize; onResized: v => root.save("aiPipSize", v) }
    Binding { target: Ai; property: "menuOpen"; value: root.open || root.aiSide !== "" }
    Binding { target: Ai; property: "free4"; value: cfg.aiFree }
    Binding { target: Ai; property: "risky"; value: cfg.aiFree && cfg.aiRisky }
    Binding { target: Ai; property: "narrate"; value: cfg.aiNarrate }
    Binding { target: Ai; property: "tone"; value: cfg.aiTone }
    Binding { target: Ai; property: "wakeLang"; value: Tongue.of(cfg) }
    Binding { target: Ai; property: "wake"; value: cfg.aiWake && cfg.aiPlace !== "off" && file.loaded && !root.locked && !toolsKit.recording }
    Connections { target: Ai; function onCalled() { if (!root.locked) { root.sit(); dash.talk(true) } } }
    AiAskFloat { cfg: root.theme; shown: !(root.open && dash.tab === 9) && !root.aiSide }
    LazyLoader { id: splash; Splash { screen: Screens.home; kind: cfg.intro; accent: cfg.color1; onReveal: root.booting = false; onDone: splash.active = false } }
    LazyLoader { id: hello; Welcome { screen: Screens.home; accent: cfg.color1; onReveal: root.booting = false; onDone: { hello.active = false; Screens.fresh = false } } }
    NewYear {
        id: feast; cfg: root.theme; desk: Qt.size(desk.width, desk.height); ready: file.loaded && !root.booting
        busy: root.locked || Screens.covered || hello.active || toolsKit.recording
        onSeen: y => root.save("nySeen", y); onStore: { writer.restart(); widgetStore.setText(JSON.stringify(cfg.widgets)) }
    }
    PartyPill { cfg: root.theme; skin: root.skin }
    Binding { target: Party; property: "cfg"; value: root.theme }
    Connections { target: Party; function onSave(key, value) { root.save(key, value) } }
    Idle { cfg: root.theme; onLockRequested: locker.lock() }
    PowerMenu { id: powers; cfg: root.theme; onLockRequested: locker.lock() }
    WidgetDesk { id: desk; screen: Screens.home; cfg: root.theme; s: root; h: widgetData; onChanged: (k, l) => root.save(k, l); onMenu: (x, y, d) => deskMenu.show(x, y, d); onLooksWanted: l => prefs.openLooks(l ? 1 : 0) }
    DeskMenu {
        id: deskMenu; cfg: root.theme
        onPicked: (what, v) => {
            if (what === "wall") root.save("_setwall", v)
            else if (what === "random") root.save("_wallRandom", true)
            else if (what === "walls") root.save("_wall", true)
            else if (what === "themes") prefs.openPage(0)
            else if (what === "looks") prefs.openLooks(0)
            else if (what === "settings") prefs.open = true
            else if (what === "remove") desk.drop(widget.id)
            else desk.start(what === "lock", what === "edit" ? widget.id : "")
        }
    }
    Notifications { id: toasts; solo: root.open; onAbsorbed: gulp.restart(); cfg: root.settings; opts: root.theme; island: Qt.rect(island.x, island.y + bar.lift, island.width, island.height); islandRadius: island.radius; skin: root.skin; layout: root.layout; dnd: root.dnd || Game.quiet; calls: !root.dnd && (!Game.quiet || cfg.gameCalls); onReceived: n => { if (Game.on) Game.missed++; root.received(n) } }
    LazyLoader { active: cfg.gameStats && (Game.on || SettingsKit.hud) && !root.locked; GameHud { s: root; cfg: root.theme } }
    Connections { target: Game; function onLeft(n) { if (cfg.gameQuiet && cfg.gameSum && !root.dnd) capsule.flash("bell", L.t("Поки тривала гра"), "+" + n) } }
}
