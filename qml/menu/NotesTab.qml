import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// вкладка «Нотатки»: список із пошуком зліва, назва й текст справа.
// Зберігається саме, у теці стану, не в проєкті
Item {
    id: n
    property var cfg
    width: 880; height: 300
    property var list: []       // { id, text, at, pin, pics }: перший рядок text це назва
    property real cur: 0        // id відкритої нотатки (час створення, в int не влазить)
    readonly property var note: list.find(x => x.id === cur) ?? null
    readonly property bool typing: edit.activeFocus || head.activeFocus || find.activeFocus || album.busy || dict.on
    property bool filling: false    // поля заповнює програма, а не людина
    property var gone: null         // щойно видалена, ще можна повернути
    property string hint: ""        // підпис кнопки під курсором
    property bool copied: false

    // ── галочки: у файлі «☐ » і «☑ », у полі порожнє місце, поверх якого намальовано квадратик ──
    readonly property string off: "\u2003\u2003"
    readonly property string done: "\u2003\u2002\u2002"
    function shown(t) { return t.replace(/^☐ /gm, off).replace(/^☑ /gm, done) }
    function stored(t) { return t.replace(/^\u2003\u2003/gm, "☐ ").replace(/^\u2003\u2002\u2002/gm, "☑ ") }
    function markLen(s) { return s.startsWith(done) ? 3 : s.startsWith(off) ? 2 : 0 }

    function split(t) {
        const i = t.indexOf("\n"), first = i < 0 ? t : t.slice(0, i)
        // довгий абзац чи пункт списку не назва
        if (first.length > 60 || /^[☐☑] /.test(first)) return ["", t]
        return [first, i < 0 ? "" : t.slice(i + 1).replace(/^\n+/, "")]
    }
    function lines(t) { return (t ?? "").split("\n").map(x => x.replace(/^[☐☑] /, "").trim()).filter(x => x) }
    function day(ms) {
        const d = new Date(ms), now = new Date()
        return Qt.formatDateTime(d, d.toDateString() === now.toDateString() ? "HH:mm" : d.getFullYear() === now.getFullYear() ? "dd.MM" : "dd.MM.yy")
    }
    function tally(t) { const all = (t ?? "").match(/^[☐☑] /gm) ?? []; return all.length ? all.filter(x => x[0] === "☑").length + "/" + all.length : "" }

    function pick(id) {
        if (id !== cur) { dict.drop(); dict.bad = ""; album.close(); album.bad = "" }
        filling = true; cur = id; copied = false
        const p = split(note?.text ?? ""); head.text = p[0]; edit.text = shown(p[1]); edit.cursorPosition = edit.length; flick.contentY = 0
        filling = false
    }
    function add() {
        find.text = ""
        const blank = list.find(x => !x.text.trim() && !x.pics?.length)
        const id = blank?.id ?? Date.now()
        if (!blank) list = [{ id: id, text: "", at: id }].concat(list)
        pick(id); arrange(); head.forceActiveFocus(); saver.restart()
    }
    function drop() {
        if (!note) return
        const i = order().indexOf(cur)
        waste(); gone = note.text.trim() || note.pics?.length ? note : null; if (gone) forget.restart()
        list = list.filter(x => x.id !== cur); arrange()
        const left = order(); pick(left[Math.min(i, left.length - 1)] ?? 0); save()
    }
    // видалене вже не повернуть: фото з нього теж прибираємо
    function waste() { if (gone?.pics?.length) Quickshell.execDetached(["rm", "-f", "--"].concat(gone.pics.map(f => album.dir + "/" + f))); gone = null }
    function pics(f) { list = list.map(x => x.id === cur ? Object.assign({}, x, { pics: f(Array.from(x.pics ?? [])), at: Date.now() }) : x); save() }
    // надиктоване стає туди, де курсор
    function insert(t) {
        if (!note) return
        const s = edit.cursorPosition, before = s > 0 ? edit.getText(s - 1, s) : ""
        edit.insert(s, (before && !/\s/.test(before) ? " " : "") + t)
    }
    function undo() { if (!gone) return; const g = gone; gone = null; list = [g].concat(list); find.text = ""; pick(g.id); arrange(); save() }
    function pin() { list = list.map(x => x.id === cur ? Object.assign({}, x, { pin: !x.pin }) : x); arrange(); save() }
    function write() {
        if (filling || !note) return
        const t = head.text + (edit.text ? "\n" + stored(edit.text) : "")
        if (note.text === t) return
        copied = false
        list = list.map(x => x.id === cur ? Object.assign({}, x, { text: t, at: Date.now() }) : x); saver.restart()
    }
    function copy() { Quickshell.execDetached(["wl-copy", "--", note.text.replace(/^\n+/, "").replace(/^☐ /gm, "[ ] ").replace(/^☑ /gm, "[x] ")]); copied = true; calm.restart() }
    function save() { saver.stop(); store.setText(JSON.stringify(list)) }

    // закріплені вгорі, далі найсвіжіші. Під час набору порядок не змінюється, щоб рядки не стрибали
    function order() {
        const q = find.text.trim().toLowerCase()
        return list.filter(x => !q || x.text.toLowerCase().includes(q))
            .sort((a, b) => (b.pin ? 1 : 0) - (a.pin ? 1 : 0) || (b.at ?? b.id) - (a.at ?? a.id)).map(x => x.id)
    }
    function arrange() {
        const want = order()
        for (let i = rows.count - 1; i >= 0; i--) if (!want.includes(rows.get(i).nid)) rows.remove(i)
        for (let i = 0; i < want.length; i++) {
            let at = -1
            for (let k = i; k < rows.count; k++) if (rows.get(k).nid === want[i]) { at = k; break }
            if (at < 0) rows.insert(i, { nid: want[i] }); else if (at !== i) rows.move(at, i, 1)
        }
    }

    onVisibleChanged: if (visible) arrange(); else { dict.drop(); album.close(); if (saver.running) save(); if (find.text) find.text = "" }
    Component.onCompleted: {
        try { const l = JSON.parse(store.text()); if (Array.isArray(l)) list = l } catch (e) {}
        arrange(); pick(order()[0] ?? 0)
    }
    ListModel { id: rows }
    FileView { id: store; path: Quickshell.statePath("memo.json"); blockLoading: true; printErrors: false }
    Timer { id: saver; interval: 500; onTriggered: n.save() }
    Timer { id: forget; interval: 7000; onTriggered: n.waste() }
    Timer { id: calm; interval: 1600; onTriggered: n.copied = false }
    Shortcut { enabled: n.visible; sequence: "Ctrl+N"; onActivated: n.add() }
    Shortcut { enabled: n.visible; sequence: "Ctrl+F"; onActivated: find.forceActiveFocus() }
    Shortcut { enabled: n.visible && !!n.note; sequence: "Ctrl+L"; onActivated: edit.tick() }

    component Tool: Btn {
        property string tip
        cfg: n.cfg
        HoverHandler { onHoveredChanged: n.hint = hovered ? parent.tip : n.hint === parent.tip ? "" : n.hint }
    }

    // ── список ──
    Rectangle {
        width: 270; height: 300; radius: 24; color: Theme.fade(0.055)
        Rectangle {
            x: 12; y: 12; width: 206; height: 34; radius: 17; color: Theme.fade(find.activeFocus ? 0.12 : 0.07)
            border { width: find.activeFocus ? 2 : 0; color: n.cfg.color1 }
            Behavior on color { ColorAnimation { duration: 150 * Load.k } }
            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 15; height: 15; name: "search"; opacity: 0.55 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: find.forceActiveFocus() }
            TextInput {
                font.family: Theme.face
                KeySound {}
                id: find
                x: 35; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter; clip: true; selectByMouse: true
                color: Theme.text; font.pixelSize: 13; selectionColor: n.cfg.color1; selectedTextColor: Theme.bg
                onTextChanged: n.arrange()
                Keys.onEscapePressed: event => { if (text) text = ""; else event.accepted = false }
                Keys.onReturnPressed: if (rows.count) { n.pick(rows.get(0).nid); edit.forceActiveFocus() }
                T { visible: !find.text; text: L.t("Пошук"); opacity: 0.45 }
            }
            T { visible: find.text !== ""; x: parent.width - 26; anchors.verticalCenter: parent.verticalCenter; text: "✕"; opacity: 0.6; MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: find.text = "" } }
        }
        Btn { x: 224; y: 12; width: 34; cfg: n.cfg; on: true; icon: "plus"; onClicked: n.add() }
        ListView {
            id: view
            x: 12; y: 56; width: 246; height: n.gone ? 188 : 232; clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
            Behavior on height { NumberAnimation { duration: 220 * Load.k; easing.type: Easing.OutCubic } }
            model: rows
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 } NumberAnimation { property: "x"; from: -24; to: 0; duration: 260; easing.type: Easing.OutCubic } }
            remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 140 } }
            move: Transition { NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic } }
            displaced: Transition { NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic } NumberAnimation { properties: "opacity"; to: 1; duration: 100 } NumberAnimation { property: "x"; to: 0; duration: 100 } }
            delegate: Rectangle {
                id: row
                required property real nid
                readonly property var it: n.list.find(x => x.id === nid) ?? null
                readonly property var parts: n.lines(it?.text)
                readonly property string score: n.tally(it?.text)
                readonly property bool sel: nid === n.cur
                width: 246; height: 48; radius: 15
                color: sel ? Qt.alpha(n.cfg.color1, 0.28) : m.containsMouse ? Theme.fade(0.1) : "transparent"
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                T { x: 14; y: 7; width: row.it?.pin ? 196 : 218; text: row.parts[0] ?? (row.it?.pics?.length ? L.t("Фото") : L.t("Порожня нотатка")); opacity: row.parts.length || row.it?.pics?.length ? 1 : 0.5; font.bold: true }
                Row {
                    x: 14; y: 26; spacing: 7
                    T { id: when; text: n.day(row.it?.at ?? row.nid); font.pixelSize: 11; opacity: 0.75 }
                    T { id: sum; visible: text !== ""; text: row.score; font { pixelSize: 11; bold: true } color: n.cfg.color1 }
                    Icon { id: cam; visible: !!row.it?.pics?.length; width: 13; height: 13; y: 1; name: "image"; tint: n.cfg.color1 }
                    T { width: 218 - when.width - 7 - (sum.visible ? sum.width + 7 : 0) - (cam.visible ? 20 : 0); text: row.parts[1] ?? ""; font.pixelSize: 11; opacity: 0.5 }
                }
                Icon { visible: !!row.it?.pin; x: 218; y: 8; width: 15; height: 15; name: "pin"; tint: n.cfg.color1 }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); n.pick(row.nid); edit.forceActiveFocus() } }
            }
        }
        T { visible: !rows.count && find.text !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: 150; text: L.t("Нічого не знайдено"); opacity: 0.5 }
        // видалили випадково: кілька секунд можна повернути
        Rectangle {
            x: 12; width: 246; height: 38; radius: 19; color: Theme.fade(0.1)
            y: n.gone ? 250 : 262; opacity: n.gone ? 1 : 0; visible: opacity > 0
            Behavior on y { NumberAnimation { duration: 220 * Load.k; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
            T { x: 15; width: 120; anchors.verticalCenter: parent.verticalCenter; text: L.t("Нотатку видалено"); font.pixelSize: 12; opacity: 0.75 }
            Btn { anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; implicitHeight: 30; cfg: n.cfg; on: true; label: L.t("Повернути"); onClicked: n.undo() }
        }
    }

    // ── нотатка ──
    Rectangle {
        x: 282; width: 598; height: 300; radius: 24; color: Theme.fade(0.055)
        border { width: edit.activeFocus || head.activeFocus ? 2 : 0; color: n.cfg.color1 }
        TextInput {
            font.family: Theme.face
            KeySound {}
            id: head
            visible: !!n.note; x: 20; y: 14; width: n.note?.pics?.length ? 436 : 558; clip: true; selectByMouse: true; maximumLength: 60
            color: Theme.text; font { pixelSize: 20; bold: true } selectionColor: n.cfg.color1; selectedTextColor: Theme.bg
            onTextChanged: n.write()
            Keys.onReturnPressed: { edit.forceActiveFocus(); edit.cursorPosition = 0 }
            Keys.onDownPressed: { edit.forceActiveFocus(); edit.cursorPosition = 0 }
            T { visible: head.text === ""; text: L.t("Назва"); font { pixelSize: 20; bold: true } opacity: 0.35 }
        }
        Flickable {
            id: flick
            visible: !!n.note
            x: 20; y: 48; width: n.note?.pics?.length ? 436 : 560; height: 196; clip: true; boundsBehavior: Flickable.StopAtBounds
            contentHeight: Math.max(height, edit.contentHeight)
            MouseArea { width: flick.width; height: flick.contentHeight; cursorShape: Qt.IBeamCursor; onClicked: { edit.forceActiveFocus(); edit.cursorPosition = edit.length } }
            TextEdit {
                font.family: Theme.face
                KeySound {}
                id: edit
                width: flick.width; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                color: Theme.text; font.pixelSize: n.cfg.noteSize ?? 15; selectionColor: n.cfg.color1; selectedTextColor: Theme.bg
                property bool busy: false
                onTextChanged: n.write()

                function lineAt(p) { return text.lastIndexOf("\n", p - 1) + 1 }
                function lineEnd(p) { const e = text.indexOf("\n", p); return e < 0 ? length : e }
                function markAt(start) { return n.markLen(text.substr(start, 3)) }
                // пункти списку справ: де стоїть квадратик і які рядки закреслити
                readonly property var marks: {
                    const dep = [width, contentHeight, font.pixelSize], out = []
                    for (let s = 0; s <= text.length; s = lineEnd(s) + 1) {
                        const k = markAt(s); if (!k) continue
                        const r = positionToRectangle(s), cuts = []
                        if (k === 3) {
                            let y = -1
                            for (let p = s + k, e = lineEnd(s); p <= e; p++) {
                                const q = positionToRectangle(p)
                                if (q.y !== y) { y = q.y; cuts.push({ x: q.x, y: q.y + q.height * 0.54, w: 0 }) }
                                const c = cuts[cuts.length - 1]; c.w = q.x - c.x
                            }
                        }
                        out.push({ at: s, done: k === 3, y: r.y, h: r.height, cuts: cuts })
                    }
                    return out
                }
                function flip(s) {
                    const k = markAt(s), put = k === 3 ? n.off : n.done, was = cursorPosition
                    busy = true; insert(s + k, put); remove(s, s + k)
                    cursorPosition = was >= s + k ? was + put.length - k : was; busy = false
                }
                // кнопка й Ctrl+L: рядок або виділені рядки стають справами й назад
                function tick() {
                    if (!activeFocus) forceActiveFocus()
                    const starts = [], to = Math.max(selectionStart, selectionEnd)
                    for (let s = lineAt(Math.min(selectionStart, selectionEnd)); s <= to; s = lineEnd(s) + 1) starts.push(s)
                    const many = starts.filter(s => lineEnd(s) > s), todo = starts.length > 1 ? many : starts
                    const clear = todo.length > 0 && todo.every(s => markAt(s))
                    busy = true
                    for (const s of todo.reverse()) { const k = markAt(s); if (clear) remove(s, s + k); else if (!k) insert(s, n.off) }
                    busy = false; settle()
                }
                // курсор не заходить під квадратик
                function settle() {
                    if (busy || n.filling || selectionStart !== selectionEnd) return
                    if (text.length !== length) { Qt.callLater(settle); return }      // курсор уже зсунувся, а text ще без нової літери
                    const s = lineAt(cursorPosition), k = markAt(s)
                    if (k && cursorPosition < s + k) cursorPosition = s + k
                }
                onCursorPositionChanged: settle()
                Keys.onPressed: event => {
                    // у буфері картинка, а не текст
                    if (event.matches(StandardKey.Paste) && !canPaste) { album.paste(); event.accepted = true; return }
                    if (selectionStart !== selectionEnd) return
                    const s = lineAt(cursorPosition), k = markAt(s), lead = cursorPosition === s + k
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        const dash = text.slice(s, cursorPosition).match(/^[-•] /)
                        if (k && lineEnd(s) === s + k) remove(s, s + k)          // порожній пункт закінчує список
                        else if (dash && lineEnd(s) === s + 2) remove(s, s + 2)
                        else if (k) insert(cursorPosition, "\n" + n.off)
                        else if (dash) insert(cursorPosition, "\n" + dash[0])
                        else return
                        event.accepted = true
                    } else if (event.key === Qt.Key_Backspace && lead && k) { remove(s, s + k); event.accepted = true }
                    else if (event.key === Qt.Key_Left && lead && k && !(event.modifiers & Qt.ShiftModifier)) { if (s > 0) cursorPosition = s - 1; event.accepted = true }
                    else if ((event.key === Qt.Key_Backspace && cursorPosition === 0) || (event.key === Qt.Key_Up && cursorRectangle.y < 2 && !(event.modifiers & Qt.ShiftModifier))) {
                        head.forceActiveFocus(); head.cursorPosition = head.length; event.accepted = true
                    }
                }
                // рядок із курсором завжди на виду
                onCursorRectangleChanged: {
                    if (n.filling) return
                    const r = cursorRectangle
                    if (r.y < flick.contentY) flick.contentY = r.y
                    else if (r.y + r.height > flick.contentY + flick.height) flick.contentY = r.y + r.height - flick.height
                }
                T { visible: edit.text === ""; text: L.t("Пиши тут…"); font.pixelSize: edit.font.pixelSize; opacity: 0.4 }

                Repeater {
                    model: edit.marks.length
                    Item {
                        id: job
                        required property int index
                        readonly property var it: edit.marks[index] ?? ({ at: 0, done: false, y: 0, h: 0, cuts: [] })
                        Rectangle {
                            readonly property int side: Math.round(edit.font.pixelSize * 1.1)
                            x: 1; y: job.it.y + (job.it.h - side) / 2; width: side; height: side; radius: 5
                            color: job.it.done ? n.cfg.color1 : box.containsMouse ? Theme.fade(0.15) : "transparent"
                            border { width: 1.5; color: job.it.done ? n.cfg.color1 : Theme.fade(0.5) }
                            Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                            scale: box.pressed ? 0.85 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
                            Icon { anchors.centerIn: parent; width: parent.width - 4; height: width; name: "check"; tint: Theme.bg; opacity: job.it.done ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
                            MouseArea { id: box; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); edit.flip(job.it.at) } }
                        }
                        Repeater {
                            model: job.it.cuts
                            Rectangle { required property var modelData; x: modelData.x; y: modelData.y; width: modelData.w; height: 1.5; color: Theme.text; opacity: 0.7 }
                        }
                    }
                }
            }
        }
        T {
            visible: !!n.note; x: 20; y: 263; font.pixelSize: 11; opacity: 0.5
            color: dict.bad || album.bad ? n.cfg.color1 : Theme.text; width: 290
            text: dict.state2 === "listen" ? L.t("Слухаю… говори, я пишу") : dict.state2 === "work" ? L.t("Розбираю сказане…") : n.hint || dict.bad || album.bad ? n.hint || dict.bad || album.bad : n.copied ? L.t("Скопійовано") : n.hint || L.t("Змінено") + " " + n.day(n.note?.at ?? n.cur)
        }
        Row {
            visible: !!n.note; anchors.right: parent.right; anchors.rightMargin: 12; y: 254; spacing: 6
            Tool {
                id: micBtn
                icon: "mic"; on: dict.on; tip: dict.on ? L.t("Досить") : dict.cloud ? L.t("Диктувати. Розпізнає Gemini") : L.t("Диктувати. Розпізнає цей комп’ютер")
                onClicked: { if (!dict.on) edit.forceActiveFocus(); dict.flip() }
                SequentialAnimation on opacity { running: dict.state2 === "listen" && n.visible; loops: Animation.Infinite; onStopped: micBtn.opacity = 1
                    NumberAnimation { to: 0.55; duration: 700; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine } }
            }
            Tool { icon: "image"; tip: L.t("Додати фото") + "  Ctrl+V"; onClicked: album.picking = true }
            Tool { icon: "todo"; tip: L.t("Список справ") + "  Ctrl+L"; onClicked: edit.tick() }
            Tool { icon: "text"; tip: L.t("Розмір тексту"); onClicked: n.cfg.noteSize = ({ 13: 15, 15: 18, 18: 22 })[n.cfg.noteSize] ?? 13 }
            Tool { icon: "copy"; tip: L.t("Копіювати"); onClicked: n.copy() }
            Tool { icon: "pin"; on: !!n.note?.pin; tip: n.note?.pin ? L.t("Відкріпити") : L.t("Закріпити вгорі"); onClicked: n.pin() }
            Tool { icon: "trash"; tip: L.t("Видалити"); onClicked: n.drop() }
        }
        DropArea { anchors.fill: parent; enabled: !!n.note; onDropped: d => { if (d.hasUrls) { album.put(d.urls.map(String)); d.accept() } } }
        NotePics {
            id: album
            visible: !!n.note; cfg: n.cfg; pics: n.note?.pics ?? []
            onDone: if (n.visible) edit.forceActiveFocus()
            onAdded: names => n.pics(l => l.concat(names))
            onRemoved: name => { n.pics(l => l.filter(x => x !== name)); Quickshell.execDetached(["rm", "-f", "--", dir + "/" + name]) }
        }
        Dictate { id: dict; cfg: n.cfg; onSaid: t => n.insert(t) }
        Column {
            visible: !n.note; anchors.centerIn: parent; spacing: 12
            Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40; name: "clip"; opacity: 0.4 }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Ще немає нотаток"); font.pixelSize: 15; opacity: 0.6 }
            Btn { anchors.horizontalCenter: parent.horizontalCenter; cfg: n.cfg; on: true; label: L.t("+  Нова нотатка"); onClicked: n.add() }
        }
    }
}
