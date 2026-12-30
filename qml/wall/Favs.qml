pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// улюблені шпалери: шляхи лежать у cfg.wallFavs. Зниклі файли не показуємо, але й не забуваємо: диск могли просто від'єднати
Singleton {
    id: q
    property var cfg
    property var gone: ({})
    signal saved(var list)
    readonly property var raw: Array.from(cfg?.wallFavs ?? [])
    readonly property var list: raw.filter(p => !gone[p])
    function has(path) { return raw.indexOf(path) >= 0 }
    function toggle(path) { if (path) saved(has(path) ? raw.filter(p => p !== path) : raw.concat(path)) }
    // folder: його мініатюри й так готують
    function check(folder) {
        for (const d of new Set(raw.map(p => p.slice(0, p.lastIndexOf("/"))))) if (d !== folder) Thumbs.warm(d)
        if (!raw.length || look.running) return
        look.command = ["sh", "-c", 'for f; do [ -f "$f" ] || printf "%s\\n" "$f"; done', "sh"].concat(raw)
        look.running = true
    }
    Process { id: look; stdout: StdioCollector { onStreamFinished: { const g = {}; for (const f of text.split("\n")) if (f) g[f] = true; if (Object.keys(g).join("\n") !== Object.keys(q.gone).join("\n")) q.gone = g } } }
}
