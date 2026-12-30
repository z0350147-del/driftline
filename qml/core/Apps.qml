pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// знайти програму, яка надіслала сповіщення: її вікно або, якщо воно закрите, ярлик
Singleton {
    id: a
    function plain(t) { return String(t ?? "").replace(/\.desktop$/, "").toLowerCase().replace(/[^\p{L}\p{N}]/gu, "") }
    function entry(note) { return (note.desk && DesktopEntries.byId(note.desk)) || (note.app && DesktopEntries.heuristicLookup(note.app)) || null }
    function window(note) {
        const e = entry(note), names = [note.desk, e?.id, e?.startupClass, note.app].map(plain).filter(n => n.length > 1)
        const all = Hyprland.toplevels.values.map(t => ({ t: t, c: plain(t.wayland?.appId || t.lastIpcObject?.class) })).filter(x => x.c)
        // спершу точний збіг, і лише потім схожі назви: «code» і «com.microsoft.VSCode»
        for (const n of names) { const x = all.find(o => o.c === n); if (x) return x.t }
        for (const n of names) if (n.length > 3) { const x = all.find(o => o.c.includes(n) || o.c.length > 3 && n.includes(o.c)); if (x) return x.t }
        return null
    }
    function known(note) { return plain(note.app) !== "driftline" && !!(window(note) || entry(note)) }
    property var next: null
    // acted: програма вже сама відкриває потрібний чат чи вкладку, лишається показати її вікно
    function show(note, acted) { if (plain(note.app) === "driftline") return; next = { desk: note.desk ?? "", app: note.app ?? "", acted: acted === true }; wait.interval = acted ? 250 : 1; wait.restart() }
    Timer { id: wait; onTriggered: {
        const n = a.next, w = a.window(n)
        if (w) Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + String(w.address).replace(/^0x/, "") + '" })')
        else if (!n.acted) Screens.open(a.entry(n))
    } }
}
