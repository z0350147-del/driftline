pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

// менеджер вікон. У Hyprland це просто він сам; niri, Sway і driftwm приходять через scripts/wm.py у тому самому вигляді,
// а для решти (labwc, Wayfire…) столи й вікна беремо зі спільних протоколів Wayland
Singleton {
    id: w
    readonly property string title: Quickshell.env("DRIFT_WM") || (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "Hyprland" : "Wayland")
    readonly property string kind: title.toLowerCase()
    readonly property bool hypr: kind === "hyprland"
    readonly property bool told: kind === "niri" || kind === "sway" || kind === "driftwm"
    readonly property bool loose: kind === "driftwm"     // полотно без столів: крапки це закладки, і жодна може не горіти
    readonly property bool spaces: hypr || view.spaces.length > 0
    readonly property bool tongues: hypr || told          // вміє сам перемикати розкладку
    readonly property bool hides: hypr || kind === "niri" || kind === "sway"     // ховає курсор за часом
    readonly property var ctl: hypr ? ["hyprctl"] : ["python3", Quickshell.shellPath("scripts/wm.py")]
    signal relayout(string name)
    signal reloaded()
    signal screencast(bool on)

    // ── те саме, що в Quickshell.Hyprland ──
    readonly property var monitors: hypr ? Hyprland.monitors : view.monitors
    readonly property var workspaces: hypr ? Hyprland.workspaces : view.workspaces
    readonly property var toplevels: hypr ? Hyprland.toplevels : view.toplevels
    readonly property var focusedMonitor: hypr ? Hyprland.focusedMonitor : view.focused
    readonly property var focusedWorkspace: hypr ? Hyprland.focusedWorkspace : view.focused?.activeWorkspace ?? null
    function refreshToplevels() { if (hypr) Hyprland.refreshToplevels() }

    // столи одного монітора: у niri в кожного свої, починаючи з першого
    function spacesOn(out) { return kind === "niri" && out ? workspaces.values.filter(s => s.out === out) : workspaces.values }
    function count(least, now, out) { return hypr || kind === "sway" ? Math.max(least, now) : Math.max(1, spacesOn(out).length) }

    function go(n, out) {
        if (!hypr) { if (told) say(["go", n, out ?? null]); else sets.item?.go(n); return }
        if (!out) { Hyprland.dispatch("hl.dsp.focus({ workspace = " + n + " })"); return }
        if (Hyprland.focusedMonitor?.name !== out) output(out)
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + n + ", on_current_monitor = true })")
    }
    function output(name) { if (hypr) Hyprland.dispatch('hl.dsp.focus({ monitor = "' + name + '" })'); else if (told) say(["output", name]) }
    function empty() { if (hypr) Hyprland.dispatch('hl.dsp.focus({ workspace = "empty" })'); else if (told) say(["empty"]) }
    // вернутись після empty: на полотні треба саме те місце, а не номер
    function back(n) { if (loose) say(["back"]); else go(n) }
    function focus(t) { if (hypr) Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + String(t.address).replace(/^0x/, "") + '" })'); else if (told) say(["focus", t.num]); else t.wayland?.activate() }
    function nextLayout() { if (hypr) Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); else if (told) say(["layout"]) }
    function exit() { if (hypr) Hyprland.dispatch("hl.dsp.exit()"); else Quickshell.execDetached(ctl.concat(["dispatch", "hl.dsp.exit()"])) }
    function reload() { Quickshell.execDetached(ctl.concat(["reload"])) }

    Connections {
        target: w.hypr ? Hyprland : null
        function onRawEvent(e) {
            if (e.name === "activelayout" && !e.data.startsWith("hl-virtual-keyboard")) w.relayout(e.data.slice(e.data.indexOf(",") + 1))      // друк ШІ йде віртуальною клавіатурою
            else if (e.name === "configreloaded") w.reloaded()
            else if (e.name === "screencast") w.screencast(e.data[0] === "1")      // рахує всі покази екрана разом: «screencast>>1,0»
        }
    }

    // ── решта ──
    property var st: null
    property string tongue: ""
    property bool cast: false
    function say(x) { if (feed.running) feed.write(JSON.stringify(x) + "\n") }
    Process {
        id: feed
        running: w.told; stdinEnabled: true
        command: w.ctl.concat(["watch"])
        stdout: SplitParser { onRead: l => {
            let s; try { s = JSON.parse(l) } catch (e) { return }
            if (s.event === "reloaded") { w.reloaded(); return }
            w.st = s
            if (s.layout && s.layout !== w.tongue) { w.tongue = s.layout; w.relayout(s.layout) }
            if (s.cast !== w.cast) { w.cast = s.cast; w.screencast(s.cast) }
        } }
        onExited: if (w.told) again.restart()
    }
    Timer { id: again; interval: 2000; onTriggered: feed.running = true }
    // окремо, бо старіший Quickshell цього ще не знає
    Loader { id: sets; active: !w.hypr && !w.told; source: active ? "WmSets.qml" : "" }

    readonly property var view: {
        const none = { spaces: [], monitors: { values: [] }, workspaces: { values: [] }, toplevels: { values: [] }, focused: null }
        if (hypr) return none
        const real = ToplevelManager.toplevels.values
        if (told) {
            if (!st) return none
            const left = real.slice(), wins = {}
            for (const x of st.wins) {
                const i = left.findIndex(t => t.appId === x.app && t.title === x.title), t = i >= 0 ? left.splice(i, 1)[0] : null
                wins[x.id] = { num: x.id, address: x.id.toString(16), title: x.title, wayland: t, lastIpcObject: { class: x.app, pid: x.pid, title: x.title } }
            }
            const pack = (id, ids, full, out) => ({ id: id, out: out, hasFullscreen: full, toplevels: { values: ids.map(i => wins[i]).filter(x => x) } })
            const mons = st.mons.map(m => ({ name: m.name, scale: m.scale, focused: m.focused, activeWorkspace: pack(m.space, m.seen, m.full, m.name) }))
            const spaces = st.spaces.map(s => pack(s.id, s.wins, false, s.out))
            return { spaces: spaces, monitors: { values: mons }, workspaces: { values: spaces }, toplevels: { values: Object.values(wins) }, focused: mons.find(m => m.focused) ?? mons[0] ?? null }
        }
        const all = real.map(t => ({ wayland: t, title: t.title, address: "", lastIpcObject: { class: t.appId, title: t.title } }))
        const list = sets.item?.list ?? [], now = Math.max(0, list.findIndex(s => s.active)) + 1, top = ToplevelManager.activeToplevel
        const spaces = list.map((s, i) => ({ id: i + 1, out: "", hasFullscreen: false, toplevels: { values: i + 1 === now ? all : [] } }))
        const mons = Quickshell.screens.map(o => {
            const on = all.filter(x => Array.from(x.wayland.screens ?? []).some(s => s.name === o.name))
            return { name: o.name, scale: o.devicePixelRatio, activeWorkspace: { id: list.length ? now : 0, hasFullscreen: on.some(x => x.wayland.fullscreen && x.wayland.activated), toplevels: { values: on } } }
        })
        return { spaces: spaces, monitors: { values: mons }, workspaces: { values: spaces }, toplevels: { values: all }, focused: mons.find(m => Array.from(top?.screens ?? []).some(s => s.name === m.name)) ?? mons[0] ?? null }
    }
}
