import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// справжній термінал на столі: оболонка, відомості про систему, монітор, цифровий дощ, музика. Розбирає вивід scripts/vt.py
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property bool keys: look === "shell"           // сюди можна друкувати
    readonly property bool typing: pad.activeFocus && Window.active
    readonly property bool near: hov.hovered || area.pressed
    readonly property bool may: live && enabled && visible
    // шрифт зі значками, якщо він є; інакше наш моноширинний
    readonly property string face: {
        const all = Qt.fontFamilies()
        for (const r of [/^JetBrainsMono N(erd Font|F)( Mono)?$/, /(Nerd Font|NF)( Mono)?$/]) { const f = all.find(n => r.test(n) && !/Symbols|Propo/.test(n)); if (f) return f }
        return mono.name
    }
    FontLoader { id: mono; source: Theme.cut("JetBrainsMono", false) }
    readonly property int px: look === "top" || look === "small" ? 12 : 13
    TextMetrics { id: one; font { family: v.face; pixelSize: v.px } text: "MMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMM" }
    readonly property real cw: one.advanceWidth / 64
    readonly property int ch: Math.ceil(v.px * 1.34)
    readonly property int cols: Math.max(2, Math.floor(box.width / cw + 0.01))
    readonly property int lines: Math.max(1, Math.floor(box.height / ch))

    // палітра з теми: основні відтінки зсунуті до кольору акценту
    readonly property var pal: {
        const a = Qt.color(cfg.color1), b = Qt.color(cfg.color2 ?? cfg.color1), dark = Theme.bg.hslLightness < 0.5
        const mix = (hx, k) => { const c = Qt.color(hx); return Qt.rgba(c.r + (a.r - c.r) * k, c.g + (a.g - c.g) * k, c.b + (a.b - c.b) * k, 1).toString() }
        const base = dark ? ["#2a2a30", "#ff6b6b", "#7ddc8c", "#f2cf6b", "#7aa8ff", "#d08cff", "#6fd8e0", "#d6d6de"] : ["#26262b", "#c93434", "#2b8a3e", "#a87400", "#2b5fc4", "#8a3fc0", "#12808c", "#55555e"]
        const o = base.map((c, i) => i === 4 ? a.toString() : i === 6 ? b.toString() : mix(c, 0.18))
        const hi = base.map((c, i) => i === 0 ? Theme.fade(0.5).toString() : i === 7 ? Theme.text.toString() : i === 4 || i === 6 ? Qt.lighter(o[i], dark ? 1.2 : 0.85).toString() : mix(dark ? Qt.lighter(c, 1.15).toString() : c, 0.1))
        return o.concat(hi)
    }
    function ink(c) { return c === "@f" ? Theme.text : c === "@b" ? Theme.bg : c[0] === "@" ? pal[Number(c.slice(1))] ?? Theme.text : c }
    // монітор малює чорне тло на весь екран: лишаємо своє
    function wall(c) { const q = ink(c); if (look === "top") { const k = Qt.color(q); if (Math.max(k.r, k.g, k.b) < 0.13) return "transparent" } return q }
    function dress(t) { return t.replace(/color="(@\d+|@b)"/g, (m, c) => `color="${ink(c)}"`) }
    // темно-сірі написи монітора на склі губляться: піднімаємо світлість
    function lift(t) { return look !== "top" || Theme.bg.hslLightness > 0.5 ? t : t.replace(/color="#([0-9a-f]{6})"/g, (m, c) => { const q = Qt.color("#" + c); return q.hslLightness > 0.5 ? m : `color="${Qt.hsla(Math.max(0, q.hslHue), q.hslSaturation, 0.5 + q.hslLightness * 0.2, 1).toString()}"` }) }

    property var rows: []               // [розмітка, тло]
    property int cx: 0
    property int cy: 0
    property bool caret: false
    property string title: ""
    property bool over: false           // програма закінчилась
    property bool bare: false           // програми немає
    readonly property var commands: ({
        shell: ["sh", "-c", 'exec "$(getent passwd "$(id -u)" | cut -d: -f7)" -i 2>/dev/null || exec sh -i'],
        fetch: ["sh", "-c", 'command -v fastfetch >/dev/null || exit 127; printf "\\033[?25l"; while :; do out=$(fastfetch --pipe false -l small -s Title:Separator:OS:Kernel:Uptime:Packages:WM:CPU:GPU:Memory:Disk 2>/dev/null); printf "\\033[H\\033[2J\\033[?7l%s" "$out"; sleep 60; done'],
        top: ["sh", "-c", 'command -v btop >/dev/null && exec btop --force-utf; command -v htop >/dev/null && exec htop; exec top'],
        rain: ["python3", Quickshell.shellPath("scripts/rain.py")],
        cava: ["sh", "-c", 'command -v cava >/dev/null || exit 127; f=$(mktemp); trap "rm -f $f" EXIT; printf "[general]\\nframerate=30\\nbar_width=2\\nbar_spacing=1\\n[output]\\nmethod=noncurses\\n[color]\\ngradient=1\\ngradient_count=2\\ngradient_color_1=\'%s\'\\ngradient_color_2=\'%s\'\\n" "$1" "$2" > "$f"; cava -p "$f"', "sh", hex(cfg.color1), hex(cfg.color2 ?? cfg.color1)]
    })
    function hex(c) { const t = Qt.color(c).toString(); return t.length === 9 ? "#" + t.slice(3) : t }
    readonly property string need: ({ fetch: "fastfetch", cava: "cava" })[look] ?? ""
    function tell(o) { if (run.running) run.write(JSON.stringify(o) + "\n") }
    function begin() {
        if (!may || cw <= 0 || box.width < 20) return
        over = bare = false; rows = []
        run.command = ["setpriv", "--pdeathsig", "TERM", "python3", Quickshell.shellPath("scripts/vt.py"), String(cols), String(lines)].concat(commands[look] ?? commands.shell); run.running = true
    }
    onMayChanged: if (run.running) tell({ hush: !may, stop: plain }); else if (may && !over) later.restart()
    onLookChanged: { run.running = false; over = false; later.restart() }
    onColsChanged: if (run.running) tell({ size: [cols, lines] })
    onLinesChanged: if (run.running) tell({ size: [cols, lines] })
    Component.onCompleted: later.restart()
    Timer { id: later; interval: 250; onTriggered: if (!run.running) v.begin() }
    Process {
        id: run
        stdinEnabled: true
        stdout: SplitParser { onRead: l => {
            let o; try { o = JSON.parse(l) } catch (e) { return }
            if (o.end !== undefined) { v.over = true; v.bare = o.end === 127 || o.end === 32512; v.caret = false; return }
            const r = v.rows.slice(0, o.n); while (r.length < o.n) r.push(["", []])
            for (const k in o.rows) r[k] = o.rows[k]
            v.rows = r; v.cx = o.cur[0]; v.cy = o.cur[1]; v.caret = o.cur[2]; v.title = o.title
        } }
        onExited: v.over = true
    }

    // ── рамка ──
    Rectangle { anchors { fill: parent; margins: 1 } radius: Math.max(20, Math.min(32, v.cfg.cardRadius)) - 1; color: Theme.bg; opacity: v.cfg.widgetSkin === "glass" && v.d?.bare !== true ? 0.4 : 0 }
    readonly property bool plain: look === "rain" || look === "cava"
    Row { visible: !v.plain; x: 16; y: 14; spacing: 7
        Repeater { model: ["#ff5f57", "#febc2e", "#28c840"]; Rectangle { required property string modelData; width: 11; height: 11; radius: 5.5; color: modelData; opacity: v.typing || !v.keys ? 1 : 0.55; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } } } }
    T { visible: !v.plain; anchors.horizontalCenter: parent.horizontalCenter; y: 11; width: parent.width - 180; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText; text: v.title || ({ shell: L.t("Термінал"), fetch: "fastfetch", top: L.t("Монітор") })[v.look] || ""; opacity: 0.6; font { pixelSize: 12; bold: true } }
    Item {
        id: box
        clip: true
        anchors { fill: parent; leftMargin: v.plain ? 14 : 16; rightMargin: v.plain ? 14 : 14; topMargin: v.plain ? 14 : 38; bottomMargin: 12 }
        Repeater {
            model: v.rows.length
            Item {
                id: row
                required property int index
                readonly property var r: v.rows[index] ?? ["", []]
                // рядок міняється лише тоді, коли справді інший
                property string key: JSON.stringify(r[1])
                property string mark: v.dress(v.lift(r[0]))
                y: index * v.ch; width: box.width; height: v.ch
                Repeater { model: row.key === "[]" ? [] : JSON.parse(row.key); Rectangle { required property var modelData; x: modelData[0] * v.cw; width: modelData[1] * v.cw + 0.5; height: v.ch; color: v.wall(modelData[2]) } }
                Text { textFormat: Text.StyledText; text: row.mark; color: Theme.text; height: v.ch; verticalAlignment: Text.AlignVCenter; font { family: v.face; pixelSize: v.px } }
            }
        }
        // курсор: повний, коли друкуємо сюди
        Rectangle {
            id: bar
            visible: v.caret && v.keys; x: v.cx * v.cw; y: v.cy * v.ch + 1; width: v.typing ? 2.5 : v.cw; height: v.ch - 2; radius: 1; color: v.typing ? v.cfg.color1 : "transparent"; border { width: v.typing ? 0 : 1; color: Qt.alpha(v.cfg.color1, 0.7) }
            Behavior on x { enabled: v.typing; NumberAnimation { duration: 70; easing.type: Easing.OutCubic } }
            SequentialAnimation on opacity { running: v.typing && bar.visible; loops: Animation.Infinite; alwaysRunToEnd: true; PauseAnimation { duration: 500 } NumberAnimation { to: 0.15; duration: 160 } PauseAnimation { duration: 320 } NumberAnimation { to: 1; duration: 160 } }
        }
    }
    // у каталозі й на картинках наборів програма не йде: показуємо, як це виглядає
    Loader { anchors.fill: box; active: !run.running && !v.over && !v.may
        sourceComponent: Item { clip: true
            T { visible: !v.plain; textFormat: Text.StyledText; font { family: v.face; pixelSize: v.px } lineHeight: 1.25
                text: v.look === "shell" ? `<font color="${v.pal[6]}">~</font> <font color="${v.pal[4]}">❯</font> ls<br>Desktop  Music  Pictures<br><font color="${v.pal[6]}">~</font> <font color="${v.pal[4]}">❯</font> ▏`
                    : v.look === "top" ? [64, 28, 47, 12, 80, 35, 55, 20].map((n, i) => `<font color="${v.pal[i % 2 ? 4 : 6]}">${"▇".repeat(n / 3)}</font><font color="${Theme.fade(0.25)}">${"▇".repeat(34 - n / 3)}</font>&nbsp;${n}%`).join("<br>")
                    : ["OS", "Kernel", "Uptime", "Shell", "WM", "CPU", "Memory"].map((n, i) => `<font color="${v.pal[4]}"><b>${n}</b></font>: ${["Linux", "7.3", "2 h", "fish", "Hyprland", "8 × 3.5 GHz", "4 / 16 GiB"][i]}`).join("<br>") }
            Repeater { model: v.look === "cava" ? 22 : 0; Rectangle { required property int index; readonly property real a: Math.abs(Math.sin(index * 0.7) * Math.cos(index * 0.31)) * 0.85 + 0.08; x: index * (box.width / 22); width: box.width / 22 - 4; height: box.height * a; y: box.height - height; color: v.cfg.color1 } }
            Repeater { model: v.look === "rain" ? 26 : 0; Column { id: fall; required property int index; x: index * (box.width / 26); y: -((index * 53) % 90)
                Repeater { model: 9 + fall.index % 7; Text { required property int index; text: "ЖЩФЯЮЭБДЛШΣΩΨ0123456789"[(index * 7 + fall.index * 5) % 23]; color: v.cfg.color1; opacity: (index + 1) / (9 + fall.index % 7); font { family: v.face; pixelSize: v.px } } } } } } }
    // закінчилось або бракує програми
    T { anchors.centerIn: parent; visible: v.over && v.bare; text: L.t("Потрібна програма") + " " + v.need; opacity: 0.7 }
    Btn { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 } visible: v.over && !v.bare && v.enabled; cfg: v.cfg; on: true; icon: "restart"; label: L.t("Запустити ще раз"); onClicked: v.begin() }

    HoverHandler { id: hov; enabled: v.keys }
    MouseArea {
        id: area
        anchors.fill: box; enabled: !v.over; acceptedButtons: v.keys ? Qt.LeftButton | Qt.MiddleButton : Qt.NoButton; cursorShape: v.keys ? Qt.IBeamCursor : Qt.ArrowCursor
        onClicked: e => { pad.forceActiveFocus(); if (e.button === Qt.MiddleButton) { clip.command = ["wl-paste", "-n", "-p", "-t", "text"]; clip.running = true } }
        property real rest: 0
        onWheel: e => { if (!v.keys && v.look !== "top") { e.accepted = false; return } rest += e.angleDelta.y / 40; const n = Math.trunc(rest); if (n) { rest -= n; v.tell({ wheel: n }) } }
    }
    Process { id: clip; stdout: StdioCollector { onStreamFinished: if (text) v.tell({ paste: text }) } }
    Item {
        id: pad
        // Ctrl з літерою шукаємо за місцем клавіші: з українською розкладкою Ctrl+C теж діє
        readonly property var spots: { const o = {}; [["qwertyuiop", 24], ["asdfghjkl", 38], ["zxcvbnm", 52]].forEach(r => { for (let i = 0; i < r[0].length; i++) o[r[1] + i] = r[0][i] }); return o }
        readonly property var names: ({ [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End", [Qt.Key_Insert]: "Insert", [Qt.Key_Delete]: "Delete", [Qt.Key_PageUp]: "PgUp", [Qt.Key_PageDown]: "PgDown", [Qt.Key_Backtab]: "BackTab" })
        Keys.onShortcutOverride: e => e.accepted = true
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier, shift = e.modifiers & Qt.ShiftModifier, alt = e.modifiers & Qt.AltModifier, c = spots[e.nativeScanCode]
            e.accepted = true
            if (ctrl && shift && c === "v" || shift && e.key === Qt.Key_Insert) { clip.command = ["wl-paste", "-n", "-t", "text"]; clip.running = true; return }
            if (shift && e.key === Qt.Key_PageUp) { v.tell({ wheel: v.lines - 1 }); return }
            if (shift && e.key === Qt.Key_PageDown) { v.tell({ wheel: 1 - v.lines }); return }
            if (names[e.key]) { v.tell({ k: names[e.key] }); return }
            if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F12) { v.tell({ k: "F" + (e.key - Qt.Key_F1 + 1) }); return }
            let t = e.key === Qt.Key_Backspace ? ctrl ? "\x17" : "\x7f" : e.key === Qt.Key_Return || e.key === Qt.Key_Enter ? "\r" : e.key === Qt.Key_Escape ? "\x1b" : e.key === Qt.Key_Tab ? "\t" : ctrl && c ? String.fromCharCode(c.charCodeAt(0) - 96) : ctrl && e.key === Qt.Key_Space ? "\0" : e.text
            if (t) v.tell({ t: (alt ? "\x1b" : "") + t })
        }
    }
}
