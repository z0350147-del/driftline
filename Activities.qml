import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import QtQuick

// що показувати в острові: коротка подія важливіша за тривалий процес
Item {
    id: a
    property var s
    property var cfg
    property var flashed: null
    property var files: []
    property bool pacman: false
    property bool recording: false
    property int remaining: 0
    property int total: 0
    property bool ready: false

    readonly property var current: flashed
        ?? (remaining > 0 ? { icon: "timer", text: "Таймер", right: s.clockText(remaining), progress: 1 - remaining / total }
        : s.tools.recording ? { icon: "rec", text: "Запис екрана", right: s.clockText(s.tools.recSec), progress: -1, stop: true }
        : recording ? { icon: "rec", text: "Запис екрана", right: "●", progress: -1 }
        : files.length ? { icon: "down", text: files[0].name, right: files[0].mb + " МБ · " + s.down.toFixed(1) + " МБ/с", progress: 2 }
        : pacman ? { icon: "down", text: "Встановлення пакетів", right: "", progress: 2 }
        : s.down > 1.5 ? { icon: "down", text: game || "Завантаження", right: (speed || s.down).toFixed(1) + " МБ/с",
            eta: game && speed > 0.1 ? eta(bytesLeft / (speed * 1e6)) : "", progress: game ? 1 - bytesLeft / bytesTotal : 2 }
        : null)

    // точна швидкість щосекунди та залишок гри зі Steam
    property real speed: 0
    property string game: ""
    property real bytesLeft: 0
    property real bytesTotal: 0
    property real acfLeft: -1
    property real lastRx: 0
    property real lastAt: 0
    function eta(sec) {
        if (sec < 60) return "менше хвилини"
        const m = Math.round(sec / 60)
        return "≈ " + (m >= 60 ? Math.floor(m / 60) + " год " + m % 60 : m) + " хв"
    }
    function measure(d) {
        const at = Date.now(), dt = (at - lastAt) / 1000
        const got = dt < 5 ? Math.max(0, d.rx - lastRx) : 0
        if (got > 0) { const v = got / dt / 1e6; speed = speed > 0 ? speed * 0.4 + v * 0.6 : v }
        else speed = 0
        lastRx = d.rx; lastAt = at
        // Steam оновлює свій файл рідко, тому між оновленнями віднімаємо скачане самі
        if (d.name !== game || d.left !== acfLeft) { acfLeft = d.left; bytesLeft = d.left }
        else bytesLeft = Math.max(0, bytesLeft - got)
        game = d.name; bytesTotal = d.total
    }
    Process {
        id: meter
        command: ["python", Quickshell.shellPath("dl.py")]
        stdout: StdioCollector { onStreamFinished: if (text) a.measure(JSON.parse(text)) }
    }
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: a.s.down > 1.5; onTriggered: meter.running = true }

    function flash(icon, text, right, progress) {
        if (!ready) return
        flashed = { icon: icon, text: text, right: right, progress: progress }
        hide.restart()
    }
    function volume() { if (cfg.osd && !s.open) flash(s.muted ? "mute" : "volume", "", Math.round(s.volume * 100) + "%", s.volume) }
    function startTimer(min) { total = min * 60; remaining = total; if (!remaining) flash("timer", "Таймер вимкнено", "", -1) }

    // USB: назву пристрою дає udev
    property var ev: ({})
    Process {
        running: a.cfg.evUsb === true
        command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--property", "--subsystem-match=usb"]
        stdout: SplitParser {
            onRead: line => {
                const i = line.indexOf("=")
                if (i > 0) { a.ev[line.slice(0, i)] = line.slice(i + 1); return }
                if (line.trim() !== "") return
                const e = a.ev; a.ev = {}
                if (e.DEVTYPE !== "usb_device" || (e.ACTION !== "add" && e.ACTION !== "remove")) return
                const name = e.ID_MODEL_FROM_DATABASE || (e.ID_MODEL || "USB-пристрій").replace(/_/g, " ")
                a.flash("usb", name, e.ACTION === "add" ? "Підключено" : "Витягнуто", -1)
            }
        }
    }
    // вихід звуку: чекаємо мить, щоб повідомлення про гучність його не перебило
    Timer { id: sinkWait; interval: 500; onTriggered: if (a.cfg.evAudio && a.s.sink) a.flash("volume", a.s.sink.description || a.s.sink.name, "Звук тут", -1) }
    property string lastNet: ""
    Process {
        running: a.cfg.evCaps === true
        command: ["sh", "-c", "while :; do cat /sys/class/leds/*capslock/brightness 2>/dev/null | grep -q '^1' && echo 1 || echo 0; sleep 0.5; done"]
        stdout: SplitParser {
            property string was: ""
            onRead: v => { if (was !== "" && v !== was) a.flash("keys", "Caps Lock", v === "1" ? "Увімкнено" : "Вимкнено", -1); was = v }
        }
    }
    Process {
        running: a.cfg.evCopy === true
        command: ["wl-paste", "--watch", "echo", "x"]
        stdout: SplitParser { onRead: a.flash("apps", "Скопійовано", "✓", -1) }
    }
    Connections {
        target: a.s.player
        function onTrackTitleChanged() { if (a.cfg.evTrack && a.s.player?.trackTitle) a.flash("note", a.s.player.trackTitle, "♪", -1) }
    }

    Timer { interval: 3000; running: true; onTriggered: a.ready = true }
    Timer { id: hide; interval: 2600; onTriggered: a.flashed = null }
    Timer {
        interval: 1000; repeat: true; running: a.remaining > 0
        onTriggered: if (--a.remaining === 0) { a.flash("timer", "Час вийшов", "", 1); Quickshell.execDetached(["notify-send", "-u", "critical", "Таймер", "Час вийшов"]) }
    }
    IpcHandler { target: "island"; function timer(min: int): void { a.startTimer(min) } }

    Process {
        id: poll
        command: ["sh", "-c", "find \"$HOME/Downloads\" -maxdepth 1 \\( -name '*.part' -o -name '*.crdownload' \\) -size +0 -printf 'F\\t%f\\t%s\\n'; [ -e /var/lib/pacman/db.lck ] && echo P; pgrep -x 'wf-recorder|gpu-screen-reco' >/dev/null && echo R; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const found = lines.filter(l => l[0] === "F").map(l => { const p = l.split("\t"); return { name: p[1].replace(/\.(part|crdownload)$/, ""), mb: (p[2] / 1048576).toFixed(1) } })
                if (a.files.length && !found.length) a.flash("down", "Завантаження завершено", "✓", 1)
                a.files = found
                a.pacman = lines.includes("P")
                a.recording = lines.includes("R")
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: poll.running = true }

    // зарядка: ноутбук, миша, навушники (все, що бачить UPower)
    Instantiator {
        model: UPower.devices.values
        delegate: Connections {
            required property var modelData
            target: modelData
            function onStateChanged() {
                const d = modelData, pct = Math.round(d.percentage * 100) + "%"
                const name = d.isLaptopBattery ? "Батарея" : d.model
                if (d.state === UPowerDeviceState.Charging) a.flash("bolt", name + ": заряджається", pct, d.percentage)
                else if (d.state === UPowerDeviceState.FullyCharged) a.flash("bolt", name + ": заряджено", pct, 1)
                else if (d.state === UPowerDeviceState.Discharging) a.flash("bolt", name + ": від батареї", pct, d.percentage)
            }
        }
    }
    Instantiator {
        model: Bluetooth.devices.values
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectedChanged() {
                const d = modelData
                a.flash("bt", d.name, d.connected ? (d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "Підключено") : "Відключено", d.connected && d.batteryAvailable ? d.battery : -1)
            }
        }
    }
    Connections {
        target: a.s
        function onVolumeChanged() { a.volume() }
        function onMutedChanged() { a.volume() }
        function onSinkChanged() { sinkWait.restart() }
        function onNetChanged() {
            const now = a.s.net
            if (a.cfg.evNet && a.lastNet && a.lastNet !== now) a.flash("net", now === "офлайн" ? "Мережа зникла" : "Мережа є", now, -1)
            a.lastNet = now === "…" ? "" : now
        }
        function onLayoutChanged() { a.flash("keys", "Розкладка", a.s.layout, -1) }
    }
}
