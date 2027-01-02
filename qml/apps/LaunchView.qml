import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// один рядок пошуку: програми, вікна, приклади, файли, інтернет
Item {
    id: v
    property var cfg
    property var opts
    property var uses: ({})     // програма -> скільки разів запускали
    property string sum: ""     // відповідь калькулятора
    property var files: []
    property bool shown: false
    property bool emoji: false  // клавіатура емодзі; «:» на початку теж її відкриває
    readonly property bool smiles: emoji || input.text.startsWith(":")
    readonly property string query: input.text.trim()
    property alias text: input.text
    signal closed()
    function start() { Emoji.on = true; emoji = false; input.text = ""; list.currentIndex = 0; input.forceActiveFocus() }

    FileView {
        id: store; path: Quickshell.statePath("launcher.json"); blockLoading: true; printErrors: false
        onLoaded: try { v.uses = JSON.parse(text()) ?? {} } catch (e) {}
    }
    function launch(app) {
        const next = Object.assign({}, uses); next[app.id] = (next[app.id] ?? 0) + 1
        uses = next; store.setText(JSON.stringify(next))
        Screens.open(app)
    }
    // 3: з початку назви, 2: з початку слова, 1: будь-де або в описі, 0: ні
    function rank(app, q) {
        const n = app.name.toLowerCase()
        if (n.startsWith(q)) return 3
        if (n.split(/[\s\-_]+/).some(p => p.startsWith(q))) return 2
        return n.includes(q) || (app.genericName ?? "").toLowerCase().includes(q) || (app.keywords ?? []).some(k => k.toLowerCase().startsWith(q)) ? 1 : 0
    }
    readonly property var rows: {
        const q = query.toLowerCase(), used = a => uses[a.id] ?? 0
        const apps = DesktopEntries.applications.values
            .map(a => ({ a: a, r: q ? rank(a, q) : 1 })).filter(x => x.r > 0)
            .sort((x, y) => y.r - x.r || used(y.a) - used(x.a) || x.a.name.localeCompare(y.a.name))
            .map(x => ({ title: x.a.name, sub: "", image: x.a.icon, run: () => v.launch(x.a) }))
        if (!q) return apps
        const wins = ToplevelManager.toplevels.values
            .filter(w => (w.title + " " + w.appId).toLowerCase().includes(q)).slice(0, 4)
            .map(w => ({ title: w.title, sub: L.t("Вікно"), glyph: "window", run: () => w.activate() }))
        const docs = files.map(f => ({ title: f.split("/").pop(), sub: f.replace(Quickshell.env("HOME"), "~").replace(/\/[^\/]*$/, ""), glyph: "file", run: () => Screens.run(["xdg-open", f]) }))
        const faces = q.length > 2 ? Emoji.find(q, 8) : []
        const smile = faces.length ? [{ title: faces.map(c => Emoji.dress(c)).join(" "), faces: true, sub: L.t("Емодзі"), glyph: "smile", stay: true, run: () => v.emoji = true }] : []
        return (sum ? [{ title: sum, sub: L.t("Скопіювати"), glyph: "calc", run: () => Quickshell.execDetached(["wl-copy", "--", sum]) }] : [])
            .concat(apps, smile, wins, docs, opts.launcherWeb === false ? [] : [{ title: query, sub: L.t("Шукати в інтернеті"), glyph: "globe", run: () => Screens.run(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(v.query)]) }])
    }
    function go(row) { if (!row) return; row.run(); if (!row.stay) v.closed() }

    onQueryChanged: { sum = ""; files = []; think.restart() }
    Timer {
        id: think; interval: 180
        onTriggered: {
            const q = v.query
            if (v.smiles) return
            if (/^[\d(.√-]/.test(q) && /\d/.test(q) && /[-+*\/^%]|\s(to|in)\s/.test(q.slice(1))) {
                calc.running = false; calc.asked = q
                calc.command = ["qalc", "-t", "-nocurrencies", (q[0] === "-" ? "0" : "") + q.replace(/,/g, ".")]; calc.running = true
            }
            if (q.length > 2 && v.opts.launcherFiles !== false) {
                finder.running = false; finder.asked = q
                finder.command = ["sh", "-c", 'find "$HOME" -mindepth 1 -maxdepth 5 -name ".*" -prune -o -name node_modules -prune -o -iname "*$1*" -print 2>/dev/null | head -n 6', "sh", q.replace(/[\\*?\[\]]/g, "\\$&")]
                finder.running = true
            }
        }
    }
    Process {
        id: calc
        property string asked
        stdout: StdioCollector { onStreamFinished: if (calc.asked === v.query && !/error|warning/i.test(text)) v.sum = text.trim().split("\n").pop() }
    }
    Process {
        id: finder
        property string asked
        stdout: StdioCollector { onStreamFinished: if (finder.asked === v.query) v.files = text.split("\n").filter(l => l) }
    }

    TextInput {
        font.family: Theme.face
        KeySound {}
        id: input
        x: 20; y: 18; width: parent.width - 76
        color: v.cfg.textColor; font.pixelSize: 20; clip: true; focus: true
        onTextChanged: list.currentIndex = 0
        Keys.onPressed: e => { if (v.smiles && pad.key(e)) e.accepted = true }
        Keys.onEscapePressed: v.closed()
        Keys.onDownPressed: e => { if (v.smiles) { pad.key(e); return } Sfx.pick(); list.moveCurrentIndexDown() }
        Keys.onUpPressed: e => { if (v.smiles) { pad.key(e); return } Sfx.pick(); list.moveCurrentIndexUp() }
        Keys.onTabPressed: e => { if (v.smiles) { pad.key(e); return } Sfx.pick(); list.currentIndex = (list.currentIndex + 1) % Math.max(1, list.count) }
        onAccepted: if (!v.smiles) v.go(v.rows[list.currentIndex])
        T { visible: !input.text; text: v.emoji ? L.t("Пошук емодзі") : L.t("Програма, файл, вікно або 12*7"); opacity: 0.5; font: input.font }
    }
    Rectangle {
        x: parent.width - 50; y: 14; width: 34; height: 34; radius: 17; color: v.smiles ? v.cfg.accent : Theme.fade(sb.containsMouse ? 0.16 : 0.07)
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        Icon { anchors.centerIn: parent; width: 20; height: 20; name: "smile"; tint: v.smiles ? Theme.bg : Theme.text }
        MouseArea { id: sb; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); if (input.text.startsWith(":")) { input.text = ""; v.emoji = false } else v.emoji = !v.emoji; input.forceActiveFocus() } }
    }
    EmojiView {
        id: pad
        anchors { fill: parent; topMargin: 58; margins: 6 }
        visible: v.smiles; live: v.shown && v.smiles; cfg: v.cfg
        query: v.query.replace(/^:/, "").trim()
        onDone: v.closed()
    }
    GridView {
        id: list
        visible: !v.smiles
        readonly property string font_: hidden_.font.family
        Text { id: hidden_; visible: false }
        anchors { fill: parent; topMargin: 62; margins: 10 }
        clip: true
        readonly property bool grid: v.opts.launcherGrid && !v.query
        cellWidth: grid ? width / 4 : width
        cellHeight: grid ? 92 : 44
        highlightMoveDuration: 180
        model: v.rows
        highlight: Rectangle { radius: 10; color: v.cfg.accent; opacity: 0.25 }
        delegate: Item {
            id: app
            required property var modelData
            required property int index
            readonly property bool grid: list.grid
            width: list.cellWidth; height: list.cellHeight
            NumberAnimation on opacity { from: 0; to: 1; duration: v.query ? 0 : 220 + Math.min(app.index, 12) * 30 }
            NumberAnimation on scale { from: v.query ? 1 : 0.6; to: 1; duration: 250 + Math.min(app.index, 12) * 30; easing.type: Load.back }
            IconImage {
                visible: !app.modelData.glyph
                x: app.grid ? (parent.width - width) / 2 : 10; y: app.grid ? 12 : 8
                width: app.grid ? 44 : 28; height: width
                source: app.modelData.glyph ? "" : Quickshell.iconPath(app.modelData.image, "application-x-executable")
            }
            Rectangle {
                visible: !!app.modelData.glyph
                x: 10; y: 8; width: 28; height: 28; radius: 9; color: Qt.alpha(v.cfg.accent, 0.22)
                Icon { anchors.centerIn: parent; width: 18; height: 18; name: app.modelData.glyph ?? ""; tint: v.cfg.accent }
            }
            T {
                x: app.grid ? 6 : 50; y: app.grid ? 64 : 12
                width: app.width - x - (hint.visible ? hint.width + 26 : 6)
                horizontalAlignment: app.grid ? Text.AlignHCenter : Text.AlignLeft
                text: app.modelData.title; font.pixelSize: app.grid ? 12 : 15; maximumLineCount: 1; font.family: app.modelData.faces ? Emoji.family : list.font_
            }
            T {
                id: hint
                visible: !!app.modelData.sub && !app.grid
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                width: Math.min(implicitWidth, app.width * 0.4); elide: Text.ElideLeft
                text: app.modelData.sub; font.pixelSize: 12; opacity: 0.5
            }
            MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: list.currentIndex = app.index; onClicked: v.go(app.modelData) }
        }
    }
}
