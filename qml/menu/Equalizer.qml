import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

// віртуальний вихід стає основним: програми -> еквалайзер -> справжній пристрій (device)
Scope {
    id: eq
    property var cfg
    readonly property var freqs: [31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    property var gains: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    readonly property var presets: [
        ["Рівно", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]], ["Бас", [7, 8, 6, 3, 0, 0, 0, 0, 0, 0]],
        ["Верхи", [0, 0, 0, 0, 0, 1, 2, 4, 5, 5]], ["Вокал", [-2, -2, -1, 1, 3, 4, 3, 1, 0, -1]],
        ["Поп", [-1, 0, 2, 3, 4, 3, 1, 0, -1, -1]], ["Рок", [4, 3, 2, 0, -1, 0, 2, 3, 4, 4]],
        ["Джаз", [3, 2, 1, 2, -1, -1, 0, 1, 2, 3]], ["Класика", [3, 3, 2, 1, 0, 0, 0, 1, 2, 3]]
    ]
    property bool failed: false
    readonly property real bass: Number(cfg.eqBass ?? 5)
    onBassChanged: push()
    property bool restarting: false
    property string device: ""
    readonly property var node: Pipewire.nodes.values.find(n => n.name === "effect_input.driftline_eq") ?? null
    readonly property var saved: cfg.eqGains

    // запас гучності: рівно стільки, скільки смуги разом підіймають у найвищій точці, інакше бас хрипить
    function preamp() {
        const sr = 48000, all = freqs.map((f, i) => filter(f, 1.41, gains[i], sr, false)).concat([filter(110, 0.7, bass, sr, true)])
        let top = 0
        for (let f = 20; f < 20000; f *= 1.06) {
            const w = 2 * Math.PI * f / sr, c = Math.cos(w), c2 = Math.cos(2 * w)
            const mag = p => p[0] * p[0] + p[1] * p[1] + p[2] * p[2] + 2 * (p[0] * p[1] + p[1] * p[2]) * c + 2 * p[0] * p[2] * c2
            top = Math.max(top, all.reduce((sum, k) => sum + 10 * Math.log10(mag(k[0]) / mag(k[1])), 0))
        }
        return top > 0.05 ? -top - 0.1 : 0
    }
    // ті самі фільтри, що й у PipeWire: [чисельник, знаменник]
    function filter(f, q, gain, sr, shelf) {
        const a = Math.pow(10, gain / 40), w = 2 * Math.PI * f / sr, c = Math.cos(w), al = Math.sin(w) / 2 / q
        if (!shelf) return [[1 + al * a, -2 * c, 1 - al * a], [1 + al / a, -2 * c, 1 - al / a]]
        const r = 2 * Math.sqrt(a) * al
        return [[a * ((a + 1) - (a - 1) * c + r), 2 * a * ((a - 1) - (a + 1) * c), a * ((a + 1) - (a - 1) * c - r)], [(a + 1) + (a - 1) * c + r, -2 * ((a - 1) + (a + 1) * c), (a + 1) + (a - 1) * c - r]]
    }
    function set(list) { gains = list.slice(); push() }
    function push() { if (!send.running) send.start() }
    function load() { if (saved && saved.length === 10) set(saved.map(Number)) }

    function config() {
        const num = v => Number(v).toFixed(2)
        const node = (name, label, f, q, g) =>
            '          { type = builtin name = ' + name + ' label = ' + label +
            ' control = { "Freq" = ' + num(f) + ' "Q" = ' + num(q) + ' "Gain" = ' + num(g) + ' } }'
        const nodes = [node("pre", "bq_highshelf", 0, 1, preamp()), node("bass", "bq_lowshelf", 110, 0.7, bass)]
        const links = ['          { output = "pre:Out" input = "bass:In" }']
        freqs.forEach((f, i) => {
            nodes.push(node("b" + i, "bq_peaking", f, 1.41, gains[i]))
            links.push('          { output = "' + (i ? "b" + (i - 1) : "bass") + ':Out" input = "b' + i + ':In" }')
        })
        return [
            'context.properties = {',
            '  log.level = 2',
            '}',
            'context.spa-libs = {',
            '  audio.convert.* = audioconvert/libspa-audioconvert',
            '  support.*       = support/libspa-support',
            '}',
            'context.modules = [',
            '  { name = libpipewire-module-rt',
            '    args = { nice.level = -11 }',
            '    flags = [ ifexists nofail ]',
            '  }',
            '  { name = libpipewire-module-protocol-native }',
            '  { name = libpipewire-module-client-node }',
            '  { name = libpipewire-module-adapter }',
            '  { name = libpipewire-module-filter-chain',
            '    args = {',
            '      node.description = "Driftline EQ"',
            '      media.name = "Driftline EQ"',
            '      filter.graph = {',
            '        nodes = [',
            nodes.join("\n"),
            '        ]',
            '        links = [',
            links.join("\n"),
            '        ]',
            '      }',
            '      audio.channels = 2',
            '      audio.position = [ FL FR ]',
            '      capture.props = {',
            '        node.name = "effect_input.driftline_eq"',
            '        media.class = Audio/Sink',
            '      }',
            '      playback.props = {',
            '        node.name = "effect_output.driftline_eq"',
            '        node.passive = true',
            '        target.object = ' + JSON.stringify(device),
            '      }',
            '    }',
            '  }',
            ']',
            ''
        ].join("\n")
    }

    function hardware(n) { return !!n && n.isSink && !n.isStream && !!n.audio && !n.name.includes("driftline_eq") }
    function start() {
        const path = Quickshell.env("XDG_RUNTIME_DIR") + "/driftline-eq.conf"
        // EasyEffects перетягує звук на себе, тому закриваємо його
        proc.command = ["sh", "-c", 'pgrep -x easyeffects >/dev/null && easyeffects -q; pkill -f "pipewire -c $2"; printf %s "$1" > "$2" && exec pipewire -c "$2"', "sh", config(), path]
        proc.running = true
    }
    function useDevice(n) {
        if (n.name === device) return
        device = n.name
        // переносимо лише вихід еквалайзера: сам він не перезапускається, тому плеєр не стає на паузу
        const out = Pipewire.nodes.values.find(x => x.name === "effect_output.driftline_eq")
        const serial = n.properties["object.serial"]
        if (proc.running && out && serial !== undefined) {
            Quickshell.execDetached(["pw-metadata", String(out.id), "target.object", String(serial), "Spa:Id"])
            return
        }
        if (proc.running) { restarting = true; proc.running = false } else { failed = false; start() }
    }
    // зробити еквалайзер основним виходом і відчепити програми, привʼязані деінде
    function claim() {
        if (!node) return
        Pipewire.preferredDefaultAudioSink = node
        const ids = Pipewire.nodes.values.filter(n => n.isStream && n.audio && !n.name.includes("driftline_eq")).map(n => String(n.id))
        Quickshell.execDetached(["sh", "-c", 'for i; do pw-metadata -d "$i" target.object; pw-metadata -d "$i" target.node; done', "sh"].concat(ids))
        push()
    }
    Timer { id: watchdog; interval: 6000; running: eq.device !== "" && !eq.node; onTriggered: eq.failed = true }
    onSavedChanged: load()
    onNodeChanged: if (node) claimTimer.restart()
    Timer { id: claimTimer; interval: 500; onTriggered: eq.claim() }
    // чекаємо, поки PipeWire віддасть список пристроїв
    Timer {
        interval: 1000; running: eq.device === ""; repeat: true
        onTriggered: {
            const d = eq.hardware(Pipewire.defaultAudioSink) ? Pipewire.defaultAudioSink : Pipewire.nodes.values.find(n => eq.hardware(n))
            if (!d) return
            eq.device = d.name
            eq.load()
            eq.start()
        }
    }

    Process {
        id: proc
        stderr: SplitParser { onRead: line => console.warn("eq:", line) }
        onExited: {
            if (eq.restarting) { eq.restarting = false; Qt.callLater(eq.start) }
            else eq.failed = true
        }
    }
    Timer {
        id: send
        interval: 40
        onTriggered: {
            if (!eq.node) return
            const p = ['"pre:Gain" ' + eq.preamp().toFixed(1), '"bass:Gain" ' + eq.bass.toFixed(1)].concat(eq.gains.map((g, i) => '"b' + i + ':Gain" ' + g.toFixed(1)))
            Quickshell.execDetached(["pw-cli", "s", String(eq.node.id), "Props", "{ params = [ " + p.join(" ") + " ] }"])
        }
    }
}
