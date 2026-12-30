pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// мініатюри картинок: робляться один раз і лежать у кеші, тому галереї відкриваються одразу
Singleton {
    id: t
    property var map: ({})          // картинка -> мініатюра
    property var fresh: ({})
    property int left: 0            // скільки ще готується
    property var busy: ({})
    readonly property string walls: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    function url(path) { return path ? "file://" + encodeURI(map[path] ?? path).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
    function warm(folder) {
        if (!folder || busy[folder]) return
        busy[folder] = true
        worker.createObject(t, { folder: folder })
    }
    function take(line) {
        const p = line.split("\t")
        if (p[0] === "todo") { left += Number(p[1]); flush.stop(); pour(); return }
        fresh[p[0]] = p[1]
        if (!flush.running) flush.start()
    }
    // мініатюра зникла (почистили кеш): до наступного разу показуємо оригінал
    function miss(path) { if (map[path] && map[path] !== path) map = Object.assign({}, map, { [path]: path }) }
    function pour() { map = Object.assign({}, map, fresh); fresh = {} }
    Timer { id: flush; interval: 120; onTriggered: t.pour() }
    Component {
        id: worker
        Process {
            id: pr
            property string folder
            property int own: 0
            running: true
            command: ["nice", "-n", "10", "python3", Quickshell.shellPath("scripts/thumbs.py"), Quickshell.env("HOME") + "/.cache/driftline/thumbs", folder]
            stdout: SplitParser { onRead: line => {
                t.take(line)
                if (line.startsWith("todo\t")) pr.own = Number(line.slice(5)); else if (pr.own > 0) { pr.own--; t.left-- }
            } }
            onExited: { t.left -= pr.own; t.pour(); t.busy[folder] = false; pr.destroy() }
        }
    }
}
