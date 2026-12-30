import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// текст пісні з lrclib.net, один на всю панель. Шукає лише тоді, коли його хтось показує
Scope {
    id: ly
    property var p
    property var users: []
    readonly property bool wanted: users.length > 0
    function use(who, on) { const has = users.indexOf(who) >= 0; if (on !== has) users = on ? users.concat([who]) : users.filter(u => u !== who) }

    readonly property string raw: p?.trackTitle ?? ""
    // прибираємо "(slowed)", "- Slowed + Reverb" тощо, інакше пошук нічого не знаходить
    readonly property string title: raw.replace(/\s*[\(\[][^\)\]]*[\)\]]/g, "").replace(/\s+-\s+(super |ultra )?(slowed|sped up|reverb|remaster|nightcore).*$/i, "").trim()
    readonly property string artist: (p?.trackArtist ?? "").replace(/\s+-\s+Topic$/i, "")
    readonly property string key: title ? title + "\n" + artist + "\n" + Math.round(p?.length ?? 0) : ""
    property var cache: ({})
    property var lines: []
    property bool synced: false
    property bool found: false
    // зберігаємо ключ, а не переклад: мову можуть змінити будь-коли
    property string note: ""
    readonly property string status: note ? L.t(note) : ""
    // рядок за часом; якщо часу в тексті немає, приблизно за місцем у пісні
    readonly property int current: {
        const t = (p?.position ?? 0) + 0.2
        if (!synced) return found && p?.length > 0 ? Math.min(lines.length - 1, Math.floor(lines.length * Math.min(1, t / p.length))) : -1
        let i = -1
        while (i + 1 < lines.length && lines[i + 1].at <= t) i++
        return i
    }

    function clear(text) { synced = false; found = false; lines = []; note = text }
    function show(r) {
        if (!r) { clear("Тексту для цього треку не знайшов"); return }
        if (r.quiet) { clear("Тут без слів, лише музика"); return }
        lines = r.lines; synced = r.synced; found = true; note = ""
    }
    function refresh() {
        if (!wanted) return
        if (!key) { clear("Нічого не грає"); return }
        if (key in cache) { show(cache[key]); return }
        clear("Шукаю текст…")
        if (!get.running) ask(false)
    }
    // спершу назва й виконавець, потім одним рядком: у відео виконавець часто записаний у назві
    function ask(loose) {
        get.key = key; get.loose = loose; get.length = p?.length ?? 0; get.bent = /slowed|sped|speed|nightcore/i.test(raw)
        get.command = ["curl", "-sfG", "--max-time", "7", "--retry", "2", "--retry-delay", "1", "https://lrclib.net/api/search"].concat(loose
            ? ["--data-urlencode", "q=" + (title.indexOf(" - ") > 0 ? title : title + " " + artist)]
            : ["--data-urlencode", "track_name=" + title, "--data-urlencode", "artist_name=" + artist])
        get.running = true
    }
    function parse(list, length, bent) {
        const near = list.filter(r => r.syncedLyrics).sort((a, b) => Math.abs(a.duration - length) - Math.abs(b.duration - length))[0]
        const k = near ? length / near.duration : 0
        // сповільнена чи пришвидшена версія: розтягуємо час рядків
        if (near && (Math.abs(near.duration - length) <= 3 || bent && k > 0.6 && k < 1.7)) {
            const z = Math.abs(near.duration - length) <= 3 ? 1 : k
            const l = near.syncedLyrics.split("\n").map(x => x.match(/^\[(\d+):([\d.]+)\]\s?(.*)$/)).filter(m => m).map(m => ({ at: (+m[1] * 60 + +m[2]) * z, text: m[3].trim() || "♪" }))
            if (l.length) return { synced: true, lines: l }
        }
        const any = list.find(r => r.plainLyrics)
        if (any) return { synced: false, lines: any.plainLyrics.split("\n").filter(t => t.trim()).map(t => ({ at: -1, text: t.trim() })) }
        return list.some(r => r.instrumental) ? { quiet: true } : null
    }
    onKeyChanged: settle.restart()
    onWantedChanged: refresh()
    // назва, виконавець і довжина приходять не одночасно
    Timer { id: settle; interval: 400; onTriggered: ly.refresh() }
    Timer { id: again; interval: 30000; onTriggered: ly.refresh() }

    Process {
        id: get
        property string key
        property bool loose
        property bool bent
        property real length
        property string out
        stdout: StdioCollector { onStreamFinished: get.out = text }
        onExited: code => {
            let list = null
            try { list = JSON.parse(out) } catch (e) {}
            out = ""
            if (code !== 0 || !Array.isArray(list)) {
                if (ly.key === key) { ly.clear("Не вдалося завантажити. Перевір мережу"); again.restart() } else Qt.callLater(ly.refresh)
                return
            }
            const r = ly.parse(list, length, bent)
            if (!r && !loose && ly.key === key) { Qt.callLater(ly.ask, true); return }
            ly.cache[key] = r
            Qt.callLater(ly.refresh)
        }
    }
    Timer { interval: 250; repeat: true; running: ly.wanted && ly.found && !!ly.p?.isPlaying; onTriggered: ly.p.positionChanged() }
}
