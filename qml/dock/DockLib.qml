import Quickshell
import QtQuick
import qs.qml.core

// спільне для дока і його налаштувань
QtObject {
    // ключ: id з .desktop-файлу, або своя кнопка "cmd:Назва|команда чи посилання"
    function entryFor(key) {
        if (key.startsWith("cmd:")) {
            const parts = key.slice(4).split("|")
            const name = parts.shift(), cmd = parts.join("|")
            const url = /^(https?:\/\/|www\.)/i.test(cmd)
            return {
                id: key, name: name, icon: url ? "applications-internet" : "utilities-terminal",
                execute: () => Screens.run(url ? ["xdg-open", cmd.startsWith("www.") ? "https://" + cmd : cmd] : ["sh", "-c", 'sh -c "$1"; :', "sh", cmd])   // sh лишається батьком: без нього pkexec відмовляє
            }
        }
        return DesktopEntries.byId(key) ?? DesktopEntries.heuristicLookup(key)
    }
    function keyOf(key) { const e = entryFor(key); return e ? e.id : key }
    // закріплені, встановлені, без повторів
    function pinned(list) {
        const out = []
        for (const x of Array.from(list ?? [])) {
            const e = entryFor(x)
            if (e && out.indexOf(e.id) < 0) out.push(e.id)
        }
        return out
    }
    // оновлює ListModel без перестворення іконок, тому нічого не блимає
    function sync(model, keys) {
        for (let i = model.count - 1; i >= 0; i--) if (keys.indexOf(model.get(i).key) < 0) model.remove(i)
        for (let i = 0; i < keys.length; i++) {
            let j = -1
            for (let n = i; n < model.count; n++) if (model.get(n).key === keys[i]) { j = n; break }
            if (j < 0) model.insert(i, { key: keys[i] })
            else if (j !== i) model.move(j, i, 1)
        }
    }
}
