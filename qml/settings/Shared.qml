pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core
import qs.qml.widgets

// вигляди із сайту спільноти й коди, якими діляться. Перевіряє їх looks.py, тут лише те, що він пропустив
Singleton {
    id: q
    readonly property string tool: Quickshell.shellPath("scripts/looks.py")
    readonly property string site: "https://z0350147-del.github.io/driftline/looks/"
    // сайт уже відкритий у браузері: другої вкладки не треба. Видно лише заголовок вікна, тож запам'ятовуємо, у якому вікні його бачили
    readonly property var tab: Wm.toplevels.values.find(t => String(t.title).startsWith("Driftline: community looks")) ?? null
    property string home: ""
    onTabChanged: if (tab) home = String(tab.address)
    Timer { id: coming; interval: 8000 }        // браузер ще запускається
    readonly property bool there: !!tab || coming.running || home !== "" && Wm.toplevels.values.some(t => String(t.address) === home)
    function visit() { coming.restart() }
    property string busy: ""        // look: дивимось на сайті, wall: качаємо шпалеру
    property string bad: ""         // code, gone, off, wall
    property string code: ""        // мій вигляд кодом
    property var found: null        // вигляд із вставленого коду
    signal ready(var look)          // шпалера вже тут, можна ставити
    property int pct: 0             // скільки шпалери вже тут
    readonly property string nook: Quickshell.statePath("looks")
    // ── посилання із сайту: driftline://look/<номер>. Шпалера їде одразу слідом, щоб «Застосувати» не змушувало чекати ──
    function bring(id) { if (!/^([a-z][a-z0-9-]{2,40}|[1-9][0-9]{0,8})$/.test(id) || busy) return; one.running = false; found = null; bad = ""; pct = 0; busy = "look"; one.command = ["python3", "-I", tool, "get", id, nook]; one.running = true }
    function heard(line) {
        if (line.startsWith("{")) { try { const l = JSON.parse(line); busy = ""; found = keep(l) } catch (e) { bad = "off" } }
        else if (line.startsWith("pic ")) { const p = line.slice(4), id = p.split("/").pop().slice(0, -4); if (found?.id === id) found = Object.assign({}, found, { pic: p }); edit(id, { pic: p }) }
        else if (line.startsWith("p ")) pct = Number(line.slice(2))
        else if (line === "gone" || line === "off") { busy = ""; bad = line }
    }
    Process { id: one; stdout: SplitParser { onRead: data => q.heard(data) } onExited: { if (q.busy === "look" && !running) { q.busy = ""; q.bad = "off" } else if (q.busy === "wall" && !walls.running) q.fetch() } }
    property var wanted: null
    property string where: ""
    function take(l, dir) { if (busy) return; bad = ""; if (!l.id || l.own) { ready(keep(l)); return } wanted = l; where = dir; busy = "wall"; if (!one.running || found?.id !== l.id) fetch() }
    function fetch() { walls.command = ["python3", "-I", tool, "wall", wanted.id, where, nook, wanted.file ?? "", wanted.path ?? ""]; walls.running = true }
    Process { id: walls; stdout: StdioCollector { onStreamFinished: { const t = text.trim(); if (!q.wanted) return; q.busy = ""; if (!t.startsWith("ok")) { q.bad = "wall"; return } const l = Object.assign({}, q.wanted, { path: t.slice(2) }); q.edit(l.id, { path: l.path }); q.ready(l) } } }

    // ── усе, що людина взяла зі спільноти, лишається на сторінці, доки вона сама не прибере ──
    property var kept: []
    FileView { id: shelf; path: Quickshell.statePath("community.json"); blockLoading: true; printErrors: false; onLoaded: try { const l = JSON.parse(text()); if (Array.isArray(l)) q.kept = l.filter(x => x?.id && x.c?.length === 3 && Array.isArray(x.desk)) } catch (e) {} }
    function put(l) { kept = l; shelf.setText(JSON.stringify(l)) }
    function keep(l) { const o = Object.assign({}, l); if (!o.id) { o.id = "own-" + Qt.md5(JSON.stringify(l)).slice(0, 12); o.own = true } const old = kept.find(x => x.id === o.id); if (old) { if (old.path) o.path = old.path; if (old.pic) o.pic = old.pic } put([o].concat(kept.filter(x => x.id !== o.id)).slice(0, 60)); return o }
    function edit(id, more) { if (kept.some(x => x.id === id)) put(kept.map(x => x.id === id ? Object.assign({}, x, more) : x)) }
    function drop(id) { if (found?.id === id) { found = null; one.running = false } if (wanted?.id === id) { wanted = null; busy = "" } put(kept.filter(x => x.id !== id)); if (/^[a-z0-9-]{1,40}$/.test(id)) Quickshell.execDetached(["sh", "-c", 'rm -f -- "$1/$2.jpg" "$1/$2"-wall.*', "sh", nook, id]) }

    // ── поділитись: без тексту нотаток, фото й усього особистого ──
    function plain(list, size) { return WidgetKit.fit(WidgetKit.norm(JSON.parse(JSON.stringify(list ?? []))), size, 1920, 1080).map(o => [o.type, o.look, o.x, o.y, Math.round(o.k * 1000) / 1000, o.bare === true].concat(o.paint ? [o.paint] : [])) }
    function pack(cfg, name, by, desk) {
        const hex = c => String(c).slice(-6), wall = String(cfg.wallpaper).split("/").pop(), at = s => s?.length === 2 ? s : [desk.width, desk.height]
        const d = { name: name, by: by, c: [hex(cfg.color1), hex(cfg.background), hex(cfg.textColor)], radius: cfg.radius, card: cfg.cardRadius, skin: cfg.widgetSkin,
            desk: plain(cfg.widgets, at(cfg.deskSize)), lock: plain(cfg.lockWidgets, at(cfg.lockSize)), look: cfg.lockLook ?? {} }
        if (wall.startsWith("driftline-")) d.wall = wall
        ask = JSON.stringify(d); code = ""; packer.running = false; packer.running = true
    }
    property string ask: ""
    signal packed(string code)
    Process { id: packer; stdinEnabled: true; command: ["python3", "-I", q.tool, "pack"]; onStarted: { write(q.ask); stdinEnabled = false } onExited: stdinEnabled = true; stdout: StdioCollector { onStreamFinished: { q.code = text.trim(); if (q.code) { q.copy(); q.packed(q.code) }
        else Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("Поки нема що публікувати"), L.t("Постав на стіл хоч один віджет і спробуй ще раз")]) } } }
    function copy() { Quickshell.execDetached(["wl-copy", "--", code]) }

    // ── вставити ──
    function paste() { found = null; bad = ""; reader.running = true }
    Process { id: reader; command: ["sh", "-c", 'timeout 3 wl-paste -n -t text 2> /dev/null | python3 -I "$1" read', "sh", q.tool]; stdout: StdioCollector { onStreamFinished: { let r = null; try { r = JSON.parse(text) } catch (e) {} q.found = r; if (!r) q.bad = "code" } } }

    // ── зі списку в справжні віджети ──
    function widgets(list, lock) {
        const now = Date.now().toString(36)
        return WidgetKit.norm(list.map((o, i) => { const w = { id: o[0] + "-" + now + i, type: o[0], look: o[1], x: o[2], y: o[3], k: o[4] }; if (o[5]) w.bare = true; if (o[6]) w.paint = o[6]; return w }))
            .filter(o => !(lock && WidgetKit.deskOnly.indexOf(o.type) >= 0))
    }
}
