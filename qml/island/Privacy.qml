import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import qs.qml.core

// хто зараз слухає мікрофон, знімає камеру чи екран
Scope {
    id: p
    property var cfg
    property bool recording: false      // свій запис екрана
    readonly property bool on: cfg.privacy !== false
    signal started(string icon, string text, string who)

    function label(n) { const x = n?.properties?.["application.name"] || n?.description || n?.name || ""; return x.charAt(0).toUpperCase() + x.slice(1) }
    function uniq(l) { return l.filter((x, i) => x && l.indexOf(x) === i) }
    // джерело не потік і не вихід: справжній мікрофон, а не звук системи
    readonly property var micLinks: on ? Pipewire.linkGroups.values.filter(l => l.source && l.target && !l.source.isStream && !l.source.isSink && l.source.audio && l.target.isStream) : []
    readonly property var camLinks: on ? Pipewire.linkGroups.values.filter(l => l.source && l.target && /^(v4l2|libcamera)_/.test(l.source.name)) : []
    PwObjectTracker { objects: p.micLinks.concat(p.camLinks, p.micLinks.map(l => l.target), p.camLinks.map(l => l.target)) }
    readonly property var mic: uniq(micLinks.filter(l => l.state === PwLinkState.Active).map(l => label(l.target)))

    property string holders: ""
    readonly property var cam: !on || !holders ? [] : uniq([].concat(...holders.split(",").map(h => h.startsWith("pipewire") ? camLinks.map(l => label(l.target)).concat(camLinks.length ? [] : [L.t("Програма")]) : [h.charAt(0).toUpperCase() + h.slice(1)])))
    Process {
        id: watcher
        running: p.on
        command: ["setpriv", "--pdeathsig", "TERM", "python3", Quickshell.shellPath("scripts/camwatch.py")]
        stdout: SplitParser { onRead: l => p.holders = l.trim() }
        onRunningChanged: if (!running) p.holders = ""
    }
    // упав: за 5 секунд піднімаємо знову, інакше крапка мовчки зникла б
    Timer { interval: 5000; running: p.on && !watcher.running; onTriggered: watcher.running = Qt.binding(() => p.on) }

    // звичайний знімок теж дає цю подію, але лише на мить: чекаємо, чи показ триває
    property bool cast: false
    readonly property bool screen: on && (cast || recording)
    // справжній показ комусь, а не свій запис: хто бере картинку, каже PipeWire
    readonly property bool casting: cast && !recording
    property real castSince: 0
    signal shown(string who, bool on, int sec)
    readonly property var castLinks: cast ? Pipewire.linkGroups.values.filter(l => l.source && l.target && /xdg-desktop-portal|xdph|niri|mutter|wlr|screen/i.test(l.source.name) && !l.source.audio) : []
    PwObjectTracker { objects: p.castLinks.map(l => l.target) }
    readonly property string castWho: castLinks.length ? nice(label(castLinks[0].target)) : ""
    function nice(n) { return /webrtc|chrom/i.test(n) ? "" : n }
    onCastingChanged: { if (casting) { castSince = Date.now(); named.restart() } else if (castSince) { named.stop(); shown("", false, Math.round((Date.now() - castSince) / 1000)); castSince = 0 } }
    Timer { id: named; interval: 400; onTriggered: p.shown(p.castWho, true, 0) }
    // дехто бере екран кадрами, і подія то вмикається, то гасне десятки разів за секунду: рахуємо лише паузу, довшу за кадр
    Timer { id: hold; interval: 1500; onTriggered: p.cast = true }
    Timer { id: rest; interval: 800; onTriggered: { hold.stop(); p.cast = false } }
    Connections { target: Wm; function onScreencast(on) { if (!on) rest.restart(); else { rest.stop(); if (!p.cast && !hold.running) hold.start() } } }

    readonly property bool any: mic.length > 0 || cam.length > 0 || screen
    // камера важливіша за мікрофон, як на айфоні
    readonly property var dots: [cam.length ? "#6ee7a8" : "", mic.length ? "#ff9f43" : "", screen ? "#ff6b61" : ""].filter(x => x)
    readonly property string who: [cam.length ? L.t("Камера: ") + cam.join(", ") : "", mic.length ? L.t("Мікрофон: ") + mic.join(", ") : "", screen ? L.t("Екран: ") + (recording ? L.t("запис") : castWho || L.t("показ")) : ""].filter(x => x).join("   ")
    property bool ready: false
    Timer { interval: 4000; running: true; onTriggered: p.ready = true }
    function tell(icon, text, now, old) { const n = now.find(x => old.indexOf(x) < 0); if (n && ready) started(icon, text, n) }
    property var oldMic: []
    property var oldCam: []
    // власна розмова голосом: крапка горить, а повідомлення поверх меню не треба
    onMicChanged: { tell("mic", L.t("Мікрофон"), mic.filter(x => x !== "Driftline"), oldMic); oldMic = mic }
    onCamChanged: { tell("video", L.t("Камера"), cam, oldCam); oldCam = cam }
}
