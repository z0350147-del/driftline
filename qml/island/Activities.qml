import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import QtQuick
import qs.qml.core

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

    // дзвінок важливіший за все: висить, поки не візьмуть чи не скинуть
    readonly property var call: Calls.ring && !s.dnd ? { icon: "call", text: Calls.ring.who, right: Calls.ring.app, eta: L.t("Дзвонить"), progress: -1, tint: "#6ee7a8", ring: Calls.ring } : null
    Connections {
        target: Calls
        function onTalkChanged() { if (Calls.talk) a.flash("call", Calls.talk, L.t("Розмова"), -1) }
        function onEnded(who, sec) { if (sec > 3) a.flash("call", L.t("Розмову завершено"), a.s.clockText(sec), -1) }
    }
    // показ екрана: сказали, хто й що, далі в рядку лишається маленький лічильник
    Connections {
        target: a.s.privacy
        function onShown(who, on, sec) { if (a.cfg.evCast) a.flash("desk", on ? L.t("Твій екран бачать") : L.t("Показ екрана завершено"), on ? who : a.s.clockText(sec), -1) }
    }
    readonly property var current: call ?? flashed
        ?? (remaining > 0 ? { icon: "timer", text: L.t("Таймер"), right: s.clockText(remaining), progress: 1 - remaining / total }
        : s.tools.recording ? { icon: "rec", text: L.t("Запис екрана"), right: s.clockText(s.tools.recSec), progress: -1, stop: true }
        : recording ? { icon: "rec", text: L.t("Запис екрана"), right: "●", progress: -1 }
        : files.length ? { icon: "down", text: files[0].name, right: files[0].mb + L.t(" МБ · ") + s.down.toFixed(1) + L.t(" МБ/с"), progress: 2 }
        : pacman ? { icon: "down", text: L.t("Встановлення пакетів"), right: "", progress: 2 }
        : s.down > 1.5 ? { icon: "down", text: game || L.t("Завантаження"), right: (speed || s.down).toFixed(1) + L.t(" МБ/с"),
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
        if (sec < 60) return L.t("менше хвилини")
        const m = Math.round(sec / 60)
        return "≈ " + (m >= 60 ? Math.floor(m / 60) + L.t(" год ") + m % 60 : m) + L.t(" хв")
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
        command: ["python3", Quickshell.shellPath("scripts/dl.py")]
        stdout: StdioCollector { onStreamFinished: if (text) a.measure(JSON.parse(text)) }
    }
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: a.s.down > 1.5; onTriggered: meter.running = true }

    // звичайний підпис; щойно показану подію підключення він не перебиває
    function flash(icon, text, right, progress) {
        if (!ready || flashed?.event && Date.now() - shownAt < 1500) return
        show({ icon: icon, text: text, right: right, progress: progress })
    }
    property real shownAt: 0
    property var queue: []
    function show(o) { flashed = o; shownAt = Date.now(); hide.interval = o.event ? 3200 : 2600; hide.restart(); if (o.event) Sfx.play(o.sound) }
    // підключення й від'єднання: кілька поспіль показуються по черзі
    function event(o) {
        if (!ready) return
        o.event = true
        if (!flashed?.event) { show(o); return }
        queue = queue.concat(o).slice(-4)
        hide.interval = Math.max(50, 1800 - (Date.now() - shownAt)); hide.restart()
    }
    function plug(icon, text, on, kind) {
        event({ icon: icon, text: text, right: on ? L.t("Підключено") : L.t("Від’єднано"), eta: kind, progress: -1, plug: on ? 1 : -1, sound: on ? "plug" : "unplug" })
    }
    function charger(on, level) {
        event({ icon: "bolt", text: on ? L.t("Заряджається") : L.t("Від’єднано від зарядки"), right: Math.round(level * 100) + "%", progress: level, plug: on ? 1 : -1, sound: on ? "plug" : "unplug" })
    }
    function low(name, level) {
        event({ icon: "bolt", text: name, right: Math.round(level * 100) + "%", eta: L.t("Час на зарядку"), progress: level, tint: "#ff6b61", plug: 0, sound: "low" })
    }
    function volume() { if (cfg.osd && !s.open) flash(s.muted ? "mute" : "volume", "", Math.round(s.volume * 100) + "%", s.volume) }
    function startTimer(min) { total = min * 60; remaining = total; if (!remaining) flash("timer", L.t("Таймер вимкнено"), "", -1) }

    // USB: назву й тип пристрою дає udev
    property var names: ({})
    function usb(e) {
        if (e.DEVTYPE !== "usb_device" || (e.ACTION !== "add" && e.ACTION !== "remove")) return
        const on = e.ACTION === "add", had = on ? null : names[e.DEVPATH]
        const i = e.ID_USB_INTERFACES ?? "", is = c => i.indexOf(":" + c) >= 0
        if (is("09")) return        // розгалужувач
        const kind = e.ID_MODEL || !had ? (is("08") ? ["drive", L.t("Флешка чи диск")] : e.ID_MEDIA_PLAYER || e.ID_GPHOTO2 || is("ff42") ? ["phone", L.t("Телефон")] : is("0e") ? ["video", L.t("Камера")]
            : is("01") ? ["head", L.t("Звук")] : is("030102") ? ["mouse", L.t("Мишка")] : is("030101") ? ["board", L.t("Клавіатура")] : ["usb", "USB"]) : had.kind
        const name = had?.name ?? (e.ID_MODEL_FROM_DATABASE || (e.ID_MODEL || L.t("USB-пристрій")).replace(/_/g, " "))
        if (on) names[e.DEVPATH] = { name: name, kind: kind }; else delete names[e.DEVPATH]
        plug(kind[0], name, on, kind[1])
    }
    // подія закінчується порожнім рядком, але він приходить аж із наступною подією, тому ще й чекаємо мить тиші
    property var ev: ({})
    function settle() { evWait.stop(); const e = ev; ev = {}; usb(e) }
    Timer { id: evWait; interval: 120; onTriggered: a.settle() }
    Process {
        running: a.cfg.evUsb === true
        // setpriv: якщо панель впаде, цей процес зникне разом із нею
        command: ["setpriv", "--pdeathsig", "TERM", "stdbuf", "-oL", "udevadm", "monitor", "--udev", "--property", "--subsystem-match=usb"]
        stdout: SplitParser {
            onRead: raw => {
                const line = raw.trim(), i = line.indexOf("=")
                if (line.startsWith("UDEV") || i < 1) { a.settle(); return }
                a.ev[line.slice(0, i)] = line.slice(i + 1); evWait.restart()
            }
        }
    }
    // монітори
    readonly property var outs: Quickshell.screens.filter(o => o.name && o.name !== "FALLBACK").map(o => ({ id: o.name, name: o.model || o.name }))
    property var had: []
    onOutsChanged: {
        const was = had; had = outs
        if (cfg.evScreen !== true || !was.length || !outs.length) return
        for (const o of outs) if (!was.some(w => w.id === o.id)) plug("desk", o.name, true, L.t("Монітор"))
        for (const w of was) if (!outs.some(o => o.id === w.id)) plug("desk", w.name, false, L.t("Монітор"))
    }
    // вихід звуку: чекаємо мить, щоб повідомлення про гучність його не перебило
    Timer { id: sinkWait; interval: 500; onTriggered: if (a.cfg.evAudio && a.s.sink) a.flash("volume", a.s.sink.description || a.s.sink.name, L.t("Звук тут"), -1) }
    property string lastNet: ""
    Process {
        running: a.cfg.evCaps === true
        command: ["bash", Quickshell.shellPath("scripts/caps.sh")]
        stdout: SplitParser {
            property string was: ""
            onRead: v => { if (was !== "" && v !== was) a.flash("keys", "Caps Lock", v === "1" ? L.t("Увімкнено") : L.t("Вимкнено"), -1); was = v }
        }
    }
    Process {
        running: a.cfg.evCopy === true
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--watch", "echo", "x"]
        stdout: SplitParser { onRead: a.flash("apps", L.t("Скопійовано"), "✓", -1) }
    }
    // інший плеєр: запам'ятовуємо, що в ньому грає, без підказки
    property string sung
    readonly property var player: s.player
    onPlayerChanged: sung = Song.title(player)
    function sing() { const t = Song.title(a.s.player); if (t === sung) return; sung = t; if (a.cfg.evTrack && t) a.flash("note", t, "♪", -1) }
    Connections {
        target: a.s.player
        function onTrackTitleChanged() { Qt.callLater(a.sing) }
        function onMetadataChanged() { Qt.callLater(a.sing) }
    }

    Timer { interval: 3000; running: true; onTriggered: a.ready = true }
    Timer { id: hide; interval: 2600; onTriggered: { if (a.queue.length) { const o = a.queue[0]; a.queue = a.queue.slice(1); a.show(o); if (a.queue.length) hide.interval = 1800 } else a.flashed = null } }
    Timer {
        interval: 1000; repeat: true; running: a.remaining > 0
        onTriggered: if (--a.remaining === 0) { a.flash("timer", L.t("Час вийшов"), "", 1); Quickshell.execDetached(["notify-send", "-u", "critical", L.t("Таймер"), L.t("Час вийшов")]) }
    }
    IpcHandler { target: "island"; function timer(min: int): void { a.startTimer(min) } function where(): string { return a.s.islandSpot() } }

    Process {
        id: poll
        command: ["sh", "-c", "for f in \"$1\"/*.part \"$1\"/*.crdownload; do [ -s \"$f\" ] && stat -c 'F\t%n\t%s' -- \"$f\"; done; { [ -e /var/lib/pacman/db.lck ] || pgrep -u 0 -f '^([^ ]*/)?(dnf5?|zypper|apt-get|apt)( -[^ ]*)* (install|in|upgrade|update|up|dup|dist-upgrade|full-upgrade|remove|rm)( |$)' >/dev/null; } && echo P; pgrep -x 'wf-recorder|gpu-screen-reco' >/dev/null && echo R; true", "sh", Dirs.downloads]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const found = lines.filter(l => l[0] === "F").map(l => { const p = l.split("\t"); return { name: p[1].split("/").pop().replace(/\.(part|crdownload)$/, ""), mb: (p[2] / 1048576).toFixed(1) } })
                if (a.files.length && !found.length) a.flash("down", L.t("Завантаження завершено"), "✓", 1)
                a.files = found
                a.pacman = lines.includes("P")
                a.recording = lines.includes("R")
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: poll.running = true }

    // зарядка: ноутбук, миша, навушники (все, що бачить UPower)
    readonly property bool laptop: UPower.displayDevice?.isLaptopBattery ?? false
    Connections {
        target: UPower
        function onOnBatteryChanged() { if (a.laptop && a.cfg.evPower) a.charger(!UPower.onBattery, UPower.displayDevice.percentage) }
    }
    Instantiator {
        model: UPower.devices.values
        delegate: Connections {
            required property var modelData
            property real was: modelData.percentage
            readonly property string name: modelData.isLaptopBattery ? L.t("Батарея") : modelData.model
            target: modelData
            function tell(eta, plug) { a.event({ icon: "bolt", text: name, right: Math.round(modelData.percentage * 100) + "%", eta: eta, progress: modelData.percentage, plug: plug, sound: plug < 0 ? "unplug" : "plug" }) }
            function onStateChanged() {
                const d = modelData
                if (!a.cfg.evPower || !(d.isLaptopBattery || d.model)) return
                if (d.state === UPowerDeviceState.FullyCharged) tell(L.t("Заряджено"), 0)
                else if (d.isLaptopBattery) return      // про ноутбук уже сказав onBattery
                else if (d.state === UPowerDeviceState.Charging) tell(L.t("Заряджається"), 1)
                else if (d.state === UPowerDeviceState.Discharging) tell(L.t("Від’єднано від зарядки"), -1)
            }
            function onPercentageChanged() {
                const d = modelData, now = d.percentage, old = was
                was = now
                if (a.cfg.evPower && (d.isLaptopBattery || d.model) && d.state === UPowerDeviceState.Discharging && now > 0 && [0.2, 0.1, 0.05].some(k => old > k && now <= k)) a.low(name, now)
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
                if (a.cfg.evBt) a.plug("bt", d.name, d.connected, d.connected && d.batteryAvailable ? L.t("Заряд") + " " + Math.round(d.battery * 100) + "%" : "Bluetooth")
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
            if (a.cfg.evNet && a.lastNet && a.lastNet !== now) { const on = now !== L.t("офлайн"); a.plug("net", on ? L.t("Мережа є") : L.t("Мережа зникла"), on, on ? now : "") }
            a.lastNet = now === "…" ? "" : now
        }
        function onLayoutChanged() { a.flash("keys", L.t("Розкладка"), a.s.layout, -1) }
    }
}
