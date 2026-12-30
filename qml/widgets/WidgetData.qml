import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// дані, спільні для віджетів столу й замка
Scope {
    id: h
    property var s
    signal lockRequested()
    readonly property var more: extra
    WidgetExtra { id: extra; s: h.s }
    property int upMin: 0
    readonly property string uptime: Math.floor(upMin / 60) + L.t(" год ") + upMin % 60 + L.t(" хв")
    property var usage: ({})
    property int unsaved: 0
    property string day: Qt.formatDate(new Date(), "yyyy-MM-dd")
    property var hist: ({ cpu: [], gpu: [], ram: [], disk: [], temp: [], down: [], up: [] })
    readonly property var wx: s.wx
    readonly property var apps: Object.entries(usage).sort((a, b) => b[1] - a[1])
    readonly property real total: apps.reduce((n, a) => n + a[1], 0)

    function span(sec) { const m = Math.floor(sec / 60); return (m >= 60 ? Math.floor(m / 60) + L.t(" год ") : "") + m % 60 + L.t(" хв") }
    function appName(id) { return DesktopEntries.heuristicLookup(id)?.name ?? id.split(".").pop() }
    function value(k) { return k === "temp" ? s.cpuTemp / 100 : s[k] }
    function label(k) { return k === "temp" ? s.cpuTemp + "°" : k === "gpu" && !s.gpuOn ? "—" : Math.round(s[k] * 100) + "%" }
    function detail(k) { return k === "cpu" ? s.deg(s.cpuTemp) : k === "gpu" ? s.deg(s.gpuTemp) : k === "ram" ? s.ramText : k === "disk" ? s.diskText : s.cpuTemp > 75 ? L.t("Гаряче") : L.t("Норма") }
    function power(id) {
        if (id === "lock") { lockRequested(); return }
        Quickshell.execDetached(["systemctl", id])
    }
    // разом із даними, а не своїм таймером: стіл перемальовується раз, а не двічі
    Connections {
        target: h.s
        function onMeasured() {
            const n = {}
            for (const k in h.hist) n[k] = h.hist[k].concat(k === "down" || k === "up" ? h.s[k] : h.value(k)).slice(-40)
            h.hist = n
        }
    }
    FileView {
        id: store; path: Quickshell.shellPath("usage.json"); blockLoading: true; printErrors: false
        onLoaded: try { const d = JSON.parse(text()); if (d.day === h.day) h.usage = d.apps } catch (e) {}
    }
    Timer {
        interval: 10000; running: true; repeat: true
        onTriggered: {
            const today = Qt.formatDate(new Date(), "yyyy-MM-dd")
            if (today !== h.day) { h.day = today; h.usage = ({}) }
            const id = ToplevelManager.activeToplevel?.appId
            if (!id || h.s.locked) return
            const u = Object.assign({}, h.usage); u[id] = (u[id] || 0) + 10; h.usage = u
            // на диск раз на хвилину
            if (++h.unsaved >= 6) { h.unsaved = 0; store.setText(JSON.stringify({ day: h.day, apps: u })) }
        }
    }
    Process {
        id: up
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector { onStreamFinished: h.upMin = Math.floor(parseFloat(text) / 60) }
    }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: up.running = true }
}
