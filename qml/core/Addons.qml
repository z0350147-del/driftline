pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// додатки, які ставляться окремо. Усю роботу робить addon.sh, тут лише стан
Singleton {
    id: a
    property string slack: ""       // on, here, new, soon, offline, busy
    property string phase: ""       // fetch, pkgs, link
    property string error: ""
    readonly property bool busy: phase !== ""
    readonly property string file: Quickshell.statePath("addon.result")
    readonly property string tool: Quickshell.shellPath("scripts/addon.sh")
    readonly property string why: ({ offline: L.t("Не вдалося завантажити. Перевір інтернет"), declined: L.t("Без пароля програми не поставити"), pkgs: L.t("Програми не доставились. Онови систему і затисни ще раз"),
        busy: L.t("У теці driftline-slack поруч уже лежить щось інше"), disk: L.t("Не вдалося записати в теку поруч із Driftline"), link: L.t("Завантажилось, але не підключилось") })[error] ?? ""
    // набір шпалер: on, new
    property string walls: ""
    property string wallDir: Thumbs.walls
    property bool wallBusy: false
    property bool wallBad: false
    function lookWalls(dir) { if (dir) wallDir = dir; if (!wallBusy) wallProbe.running = true }
    function getWalls() { if (wallBusy) return; wallBad = false; wallBusy = true; wallWork.running = true }
    Process { id: wallProbe; command: ["bash", a.tool, "walls", a.wallDir]; stdout: StdioCollector { onStreamFinished: a.walls = text.trim() } }
    Process { id: wallWork; command: ["bash", a.tool, "walls-get", a.wallDir, Quickshell.statePath("walls.result")]; onExited: code => { a.wallBusy = false; a.wallBad = code !== 0; a.lookWalls(); Thumbs.warm(a.wallDir) } }
    function look() { if (!busy) probe.running = true }
    function install() { if (busy) return; error = ""; phase = "fetch"; work.running = true }
    function remove() { if (busy) return; error = ""; drop.running = true }
    function open() { Screens.run(["bash", tool, "open"]) }
    Process { id: probe; command: ["bash", a.tool, "status"]; stdout: StdioCollector { onStreamFinished: { a.slack = text.trim(); Screens.slack = a.slack === "on" } } }
    Process { id: drop; command: ["bash", a.tool, "remove"]; onExited: a.look() }
    Process {
        id: work
        command: ["bash", a.tool, "install", a.file]
        onExited: { res.reload(); res.waitForJob(); const r = res.text().trim().split(" "); a.phase = ""; if (r[0] === "fail") a.error = r[1]; a.look() }
    }
    FileView { id: res; path: a.file; printErrors: false; watchChanges: a.busy; onFileChanged: reload(); onLoaded: { const p = text().trim(); if (a.busy && ["fetch", "pkgs", "link"].indexOf(p) >= 0) a.phase = p } }
}
