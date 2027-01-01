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
    property string busy: ""        // look: дивимось на сайті, wall: качаємо шпалеру
    property string bad: ""         // code, gone, off, wall
    property string code: ""        // мій вигляд кодом
    property var found: null        // вигляд із вставленого коду
    signal ready(var look)          // шпалера вже тут, можна ставити
    // сайт ще не відкрили чи немає мережі: кажемо про це, а не показуємо порожню сторінку
    property string visiting: ""
    function visit(url) { if (probe.running) return; visiting = url; probe.running = true }
    Process { id: probe; command: ["python3", "-I", q.tool, "live"]; stdout: StdioCollector { onStreamFinished: if (text.trim() === "yes") Screens.run(["xdg-open", q.visiting])
        else Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("Спільнота поки недоступна"), L.t("Сайт ще не відповідає. Спробуй трохи згодом")]) } }
    // ── посилання із сайту: driftline://look/<номер> ──
    function bring(id) { if (!/^([a-z][a-z0-9-]{2,40}|[1-9][0-9]{0,8})$/.test(id) || busy) return; found = null; bad = ""; busy = "look"; one.command = ["python3", "-I", tool, "get", id, Quickshell.statePath("looks")]; one.running = true }
    Process { id: one; stdout: StdioCollector { onStreamFinished: { q.busy = ""; try { q.found = JSON.parse(text) } catch (e) { q.bad = text.trim() === "gone" ? "gone" : "off" } } } }
    property var wanted: null
    function take(l, dir) { if (busy) return; bad = ""; if (!l.id) return ready(l); wanted = l; busy = "wall"; walls.command = ["python3", "-I", tool, "wall", l.id, dir]; walls.running = true }
    Process { id: walls; stdout: StdioCollector { onStreamFinished: { const t = text.trim(); q.busy = ""; if (!t.startsWith("ok")) { q.bad = "wall"; return } q.ready(Object.assign({}, q.wanted, { path: t.slice(2) })) } } }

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
    Process { id: packer; stdinEnabled: true; command: ["python3", "-I", q.tool, "pack"]; onStarted: { write(q.ask); stdinEnabled = false } onExited: stdinEnabled = true; stdout: StdioCollector { onStreamFinished: { q.code = text.trim(); if (q.code) { q.copy(); q.packed(q.code) } } } }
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
