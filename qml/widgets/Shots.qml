pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// картинки готових виглядів. Малює їх ShotMaker у фоні, один раз на тему; лежать у кеші, тому сторінка відкривається одразу
Singleton {
    id: q
    readonly property string dir: Quickshell.env("HOME") + "/.cache/driftline/looks"
    property var have: ({})         // назва файла → є на диску
    property bool known: false      // список файлів уже прочитано
    property var last: ({})         // набір і мова → остання картинка: видно, поки малюється нова
    property int open: 0            // сторінку відкрито: малюємо жвавіше
    property bool lock: false       // яка вкладка перед очима: її картинки першими
    readonly property var all: WidgetSets.desks.map(s => ({ set: s, lock: false })).concat(WidgetSets.locks.map(s => ({ set: s, lock: true })))
    function era(cfg) { return ["1", cfg.color1, cfg.background, cfg.textColor, cfg.widgetSkin, cfg.cardRadius, cfg.lang].join() }
    function id(set, lock) { return (lock ? "l-" : "d-") + set.id }
    // набір, що пройшов крізь модель, має інший порядок ключів, тому відбиток беремо з першоджерела
    readonly property var prints: { const o = {}; for (const j of all) o[id(j.set, j.lock)] = JSON.stringify(j.set.lock ? [j.set.lock, j.set.look] : j.set.desk); return o }
    function file(set, lock, era) { const i = id(set, lock); return i + "-" + Qt.md5(era + prints[i]) + ".png" }
    function made(set, lock, name, lang) { have = Object.assign({}, have, { [name]: true }); last = Object.assign({}, last, { [id(set, lock) + lang]: name }) }
    // файл зник (почистили кеш): малюємо ще раз, але лише раз, щоб не крутитись на повному диску
    property var gone: ({})
    function lost(name) { if (!name || gone[name]) return; gone[name] = true; const h = Object.assign({}, have); delete h[name]; const l = {}; for (const k in last) if (last[k] !== name) l[k] = last[k]; last = l; have = h }
    Process {
        running: true; command: ["sh", "-c", 'mkdir -p "$1" && cd "$1" && ls -t | tail -n +200 | while read -r f; do rm -f -- "$f"; done; ls', "sh", q.dir]
        stdout: StdioCollector { onStreamFinished: { const h = {}; for (const f of text.split("\n")) if (f) h[f] = true; q.have = h; q.known = true } }
    }
}
