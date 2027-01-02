import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// редактор знімка: обрізати, домалювати, підписати, приховати. Усе в пікселях знімка, тому якість не падає
Item {
    id: ed
    property var cfg
    property string file            // що правимо
    property string to              // куди зберегти; порожньо: новий файл у теку знімків
    property string still: ""
    property bool shown: false
    property string tool: "arrow"
    property color hue: "#ff453a"
    property int thick: 1           // 0, 1, 2
    property var items: []
    property var crop: null         // { x, y, w, h } або весь знімок
    property var past: []
    property var next: []
    property var live: null         // що малюється просто зараз
    property string sel: ""
    property int serial: 0
    property bool busy: false
    property bool sure: false       // Esc уже натиснули раз
    readonly property bool dirty: past.length > 0
    readonly property int pw: pic.implicitWidth
    readonly property int ph: pic.implicitHeight
    readonly property rect cut: crop && tool !== "crop" ? Qt.rect(crop.x, crop.y, crop.w, crop.h) : Qt.rect(0, 0, pw, ph)
    // дрібний знімок показуємо більшим, але не більш як утричі
    readonly property real fit: pw ? Math.min((width - 120) / cut.width, (height - 230) / cut.height, 3 / dpr) : 1
    property real dpr: 1
    readonly property real pen: [3, 5.5, 10][thick] / Math.max(0.05, Math.min((width - 120) / Math.max(1, pw), (height - 230) / Math.max(1, ph), 3 / dpr))
    signal closed()
    signal done(string file, bool kept, int w, int h)
    signal failed()

    readonly property var tools: [["move", "mMove", L.t("Рухати"), "V", 55], ["crop", "crop", L.t("Обрізати"), "C", 54], ["arrow", "mArrow", L.t("Стрілка"), "A", 38], ["pen", "pen", L.t("Олівець"), "P", 33], ["mark", "mMark", L.t("Маркер"), "H", 43], ["line", "mLine", L.t("Лінія"), "L", 46], ["rect", "mRect", L.t("Рамка"), "R", 27], ["oval", "mOval", L.t("Овал"), "O", 32], ["text", "mText", L.t("Текст"), "T", 28], ["num", "mNum", L.t("Номер"), "N", 57], ["blur", "mBlur", L.t("Приховати"), "B", 56]]
    readonly property var hues: ["#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#0a84ff", "#bf5af2", "#ffffff", "#000000"]

    function begin(f, t) {
        file = f; to = t; items = []; crop = null; past = []; next = []; live = null; sel = ""; busy = false; sure = false; write.visible = false
        still = "file://" + encodeURI(f).replace(/#/g, "%23").replace(/\?/g, "%3F") + "?" + Date.now(); shown = true; forceActiveFocus()
    }
    function leave() { if (!shown) return; shown = false; off.restart() }
    Timer { id: off; interval: 240; onTriggered: { ed.still = ""; ed.closed() } }
    function keep() { past = past.concat([{ i: items, c: crop }]).slice(-80); next = []; sure = false }
    function undo() { if (write.visible) { write.drop(); return } if (!past.length) return; const p = past[past.length - 1]; next = next.concat([{ i: items, c: crop }]); past = past.slice(0, -1); items = p.i; crop = p.c; sel = ""; frameBox.sync() }
    function redo() { if (!next.length) return; const p = next[next.length - 1]; past = past.concat([{ i: items, c: crop }]); next = next.slice(0, -1); items = p.i; crop = p.c; sel = ""; frameBox.sync() }
    function put(m) { keep(); m.id = "m" + (++serial); items = items.concat([m]) }
    function pick(t) { write.commit(); if (tool === "crop" && t !== "crop") frameBox.apply(); tool = t; sel = ""; if (t === "crop") frameBox.sync() }
    function wipe() { if (!sel) return; keep(); items = items.filter(o => o.id !== sel); sel = "" }
    function paint(c) { hue = c; if (sel) { keep(); items = items.map(o => o.id === sel ? Object.assign({}, o, { hue: String(c) }) : o) } }
    function ask() { if (dirty && !sure) { sure = true; calm.restart() } else leave() }
    Timer { id: calm; interval: 2600; onTriggered: ed.sure = false }
    // малюнок у повному розмірі → файл → буфер. Масштаб вікна QML знає неточно, тому файл звіряємо й за потреби знімаємо ще раз
    property real zoom: 0
    function save(file_, again) {
        if (busy && !again || !pw) return
        write.commit(); if (tool === "crop") pick("arrow")
        sel = ""; busy = true; Qt.callLater(() => {
            const w = cut.width, h = cut.height, z = zoom || dpr || 1, tmp = Quickshell.env("XDG_RUNTIME_DIR") + "/driftline-drawn.png"
            if (!frame.grabToImage(r => { if (!r.saveToFile(tmp)) { ed.busy = false; ed.failed(); return } out.size_ = [w, h]; out.keeps = file_; out.command = ["sh", "-c", `t=$1; s=$(magick identify -format %wx%h "$t"); [ "$s" = "$5" ] || { [ "$6" = 1 ] && { echo "size $s"; exit; }; magick "$t" -resize "$5!" "$t"; }
                if [ "$2" = 1 ]; then f=$3; [ -n "$f" ] || { mkdir -p "$4" && f=$4/$(date +%F_%H-%M-%S).png; }; cp "$t" "$f.part" && mv "$f.part" "$f" || { rm -f "$f.part"; echo bad; exit; }; fi
                wl-copy -t image/png < "$t" >/dev/null 2>&1; echo "ok $f"`, "sh", tmp, file_ ? "1" : "0", ed.to, Dirs.pics + "/Screenshots", w + "x" + h, again ? "0" : "1"]; out.asked = w / z; out.running = true }, Qt.size(w / z, h / z))) { ed.busy = false; ed.failed() }
        })
    }
    Process { id: out; property var size_: [1, 1]; property bool keeps: false; property real asked: 1
        stdout: StdioCollector { onStreamFinished: { const r = text.trim(); if (r.startsWith("size ")) { ed.zoom = parseInt(r.slice(5)) / out.asked; ed.save(out.keeps, true); return } ed.busy = false; if (!r.startsWith("ok")) { ed.failed(); return } ed.leave(); ed.done(out.keeps ? r.slice(3) : "", out.keeps, out.size_[0], out.size_[1]) } } }

    Keys.onPressed: e => {
        const c = e.nativeScanCode, ctrl = e.modifiers & Qt.ControlModifier, shift = e.modifiers & Qt.ShiftModifier
        e.accepted = true
        if (ctrl) {
            if (c === 29 || c === 52 && shift) redo(); else if (c === 52) undo()
            else if (c === 54) save(false); else if (c === 39) save(true); else e.accepted = false
            return
        }
        if (e.key === Qt.Key_Escape) { if (live) live = null; else if (sel) sel = ""; else if (tool === "crop") { frameBox.sync(); pick("arrow") } else ask() }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (tool === "crop") pick("arrow"); else save(true) }
        else if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) wipe()
        else if (c >= 10 && c <= 17) paint(hues[c - 10])
        else if (c === 34 || c === 35) thick = Math.max(0, Math.min(2, thick + (c === 35 ? 1 : -1)))
        else { const t = tools.find(o => o[4] === c); if (t) pick(t[0]); else e.accepted = false }
    }

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: ed.shown ? 0.86 : 0; Behavior on opacity { NumberAnimation { duration: 220 * Load.k } } }
    MouseArea { anchors.fill: parent; onClicked: { write.commit(); ed.sel = "" } onWheel: e => ed.thick = Math.max(0, Math.min(2, ed.thick + (e.angleDelta.y > 0 ? 1 : -1))) }

    // ── знімок ──
    Item {
        id: hold
        anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - 104 - height) / 2 + 4
        width: ed.cut.width * ed.fit; height: ed.cut.height * ed.fit
        opacity: ed.shown && pic.status === Image.Ready ? 1 : 0; scale: ed.shown && pic.status === Image.Ready ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: 220 * Load.k } } Behavior on scale { NumberAnimation { duration: 340 * Load.k; easing.type: Easing.OutCubic } }
        Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border { width: 1; color: "#33ffffff" } }
        Item {
            id: frame
            width: ed.cut.width; height: ed.cut.height; clip: true; scale: ed.fit; transformOrigin: Item.TopLeft
            Item {
                id: stage
                x: -ed.cut.x; y: -ed.cut.y; width: ed.pw; height: ed.ph
                Image { id: pic; source: ed.still; cache: false; asynchronous: true; smooth: ed.fit * ed.dpr < 1.5 || ed.busy; mipmap: ed.fit * ed.dpr < 0.6 && !ed.busy }
                Repeater {
                    model: ScriptModel { values: ed.items; objectProp: "id" }
                    ShotMark { required property var modelData; m: modelData; still: ed.still; full: Qt.size(ed.pw, ed.ph) }
                }
                ShotMark { visible: !!ed.live; m: ed.live; still: ed.still; full: Qt.size(ed.pw, ed.ph) }
            }
        }
        // ── миша ──
        MouseArea {
            id: hand
            anchors.fill: parent; hoverEnabled: true; enabled: ed.shown && ed.tool !== "crop"
            cursorShape: ed.tool === "move" ? drag_ ? Qt.ClosedHandCursor : Qt.OpenHandCursor : ed.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
            property var drag_: null
            function at(e) { return [Math.round(e.x / ed.fit + ed.cut.x), Math.round(e.y / ed.fit + ed.cut.y)] }
            function hit(p) { const near = 8 / ed.fit; for (let i = ed.items.length - 1; i >= 0; i--) { const o = ed.items[i], b = ed.boxOf(o); if (p[0] > b.x - near && p[1] > b.y - near && p[0] < b.right + near && p[1] < b.bottom + near) return o } return null }
            onPressed: e => {
                if (write.visible) { write.commit(); if (ed.tool === "text") { ed.forceActiveFocus(); return } }
                ed.forceActiveFocus(); const p = at(e), t = ed.tool
                if (t === "move") { const o = hit(p); ed.sel = o ? o.id : ""; if (o) drag_ = { o: o, p: p, before: ed.items, moved: false } }
                else if (t === "text") write.start(p)
                else if (t === "num") ed.put({ k: "num", x: p[0], y: p[1], hue: String(ed.hue), w: ed.pen, n: ed.items.reduce((a, o) => o.k === "num" ? Math.max(a, o.n) : a, 0) + 1 })
                else if (t === "pen" || t === "mark") ed.live = { k: t, pts: [p], hue: String(ed.hue), w: ed.pen }
                else ed.live = { k: t, x: p[0], y: p[1], x2: p[0], y2: p[1], hue: String(ed.hue), w: t === "blur" ? Math.max(10, Math.round(ed.pw / 110), ed.pen * 2.4) : ed.pen }
            }
            onPositionChanged: e => {
                if (!pressed) return
                let p = at(e); const l = ed.live
                if (drag_) {
                    const dx = p[0] - drag_.p[0], dy = p[1] - drag_.p[1]; if (!drag_.moved && Math.hypot(dx, dy) < 3 / ed.fit) return
                    if (!drag_.moved) { ed.keep(); drag_.moved = true }
                    const o = drag_.o, n = Object.assign({}, o)
                    if (o.pts) n.pts = o.pts.map(q => [q[0] + dx, q[1] + dy]); else { n.x = o.x + dx; n.y = o.y + dy; if (o.x2 !== undefined) { n.x2 = o.x2 + dx; n.y2 = o.y2 + dy } }
                    ed.items = ed.items.map(q => q.id === o.id ? n : q); return
                }
                if (!l) return
                const shift = e.modifiers & Qt.ShiftModifier
                if (l.pts) {
                    const z = l.pts[l.pts.length - 1]
                    if (shift) { ed.live = Object.assign({}, l, { pts: [l.pts[0], Math.abs(p[0] - l.pts[0][0]) > Math.abs(p[1] - l.pts[0][1]) ? [p[0], l.pts[0][1]] : [l.pts[0][0], p[1]]] }); return }
                    if (Math.hypot(p[0] - z[0], p[1] - z[1]) < 2.5 / ed.fit) return
                    ed.live = Object.assign({}, l, { pts: l.pts.concat([p]) }); return
                }
                if (shift) { const dx = p[0] - l.x, dy = p[1] - l.y
                    if (l.k === "arrow" || l.k === "line") { const a = Math.round(Math.atan2(dy, dx) / (Math.PI / 12)) * Math.PI / 12, r = Math.hypot(dx, dy); p = [l.x + r * Math.cos(a), l.y + r * Math.sin(a)] }
                    else { const d = Math.max(Math.abs(dx), Math.abs(dy)); p = [l.x + d * (dx < 0 ? -1 : 1), l.y + d * (dy < 0 ? -1 : 1)] } }
                ed.live = Object.assign({}, l, { x2: p[0], y2: p[1] })
            }
            onReleased: { drag_ = null; const l = ed.live; ed.live = null; if (!l) return
                if (l.pts ? true : Math.hypot(l.x2 - l.x, l.y2 - l.y) > 6 / ed.fit) ed.put(l) }
            onCanceled: { drag_ = null; ed.live = null }
            onDoubleClicked: e => { if (ed.tool !== "move") return; const o = hit(at(e)); if (o?.k === "text") write.edit(o) }
            onWheel: e => ed.thick = Math.max(0, Math.min(2, ed.thick + (e.angleDelta.y > 0 ? 1 : -1)))
        }
        // вибране
        Rectangle {
            readonly property var o: ed.items.find(q => q.id === ed.sel)
            readonly property rect b: o ? ed.boxOf(o) : Qt.rect(0, 0, 0, 0)
            visible: !!o && !ed.busy; x: (b.x - ed.cut.x) * ed.fit - 8; y: (b.y - ed.cut.y) * ed.fit - 8; width: b.width * ed.fit + 16; height: b.height * ed.fit + 16
            color: "transparent"; radius: 8; border { width: 2; color: ed.cfg.color1 }
            Rectangle { x: parent.width - 13; y: -13; width: 26; height: 26; radius: 13; color: "#ff453a"; Icon { anchors.centerIn: parent; width: 14; height: 14; name: "trash"; tint: "#ffffff" } MouseArea { anchors.fill: parent; onClicked: ed.wipe() } }
        }
        // ── напис ──
        TextEdit {
            id: write
            property var p: [0, 0]
            property string old: ""
            visible: false; x: (p[0] - ed.cut.x) * ed.fit; y: (p[1] - ed.cut.y) * ed.fit; color: ed.hue; selectByMouse: true; textFormat: TextEdit.PlainText
            font { family: Theme.face; pixelSize: Math.max(8, ed.pen * 6) * ed.fit; bold: true }
            selectionColor: ed.cfg.color1
            KeySound {}
            function start(at) { old = ""; p = [at[0], Math.round(at[1] - ed.pen * 4)]; text = ""; visible = true; forceActiveFocus() }
            function edit(o) { ed.pick("text"); old = o.id; ed.hue = o.hue; p = [o.x, o.y]; text = o.t; visible = true; selectAll(); forceActiveFocus() }
            function drop() { visible = false; text = ""; ed.forceActiveFocus() }
            function commit() {
                if (!visible) return
                const t = text.trim(), o = old; visible = false; ed.forceActiveFocus()
                const was = ed.items.find(q => q.id === o)
                if (was) { ed.keep(); ed.items = t ? ed.items.map(q => q.id === o ? Object.assign({}, q, { t: t, hue: String(ed.hue) }) : q) : ed.items.filter(q => q.id !== o) }
                else if (t) ed.put({ k: "text", x: p[0], y: p[1], t: t, hue: String(ed.hue), w: ed.pen })
            }
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { drop(); e.accepted = true }
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) { commit(); e.accepted = true }
            }
            Rectangle { z: -1; anchors.fill: parent; anchors.margins: -8; radius: 10; color: "#40000000"; border { width: 2; color: ed.cfg.color1 } }
            T { visible: !write.text; text: L.t("Пиши тут"); color: ed.hue; opacity: 0.5; font: write.font }
        }
        // ── обрізання ──
        Item {
            id: frameBox
            anchors.fill: parent; visible: ed.tool === "crop"
            property rect r: Qt.rect(0, 0, 1, 1)
            function sync() { const c = ed.crop; r = c ? Qt.rect(c.x, c.y, c.w, c.h) : Qt.rect(0, 0, ed.pw, ed.ph) }
            function apply() {
                const c = { x: Math.round(r.x), y: Math.round(r.y), w: Math.round(r.width), h: Math.round(r.height) }, all = c.w >= ed.pw && c.h >= ed.ph
                if (all ? !ed.crop : ed.crop && ["x", "y", "w", "h"].every(q => ed.crop[q] === c[q])) return
                ed.keep(); ed.crop = all ? null : c
            }
            readonly property rect v: Qt.rect(r.x * ed.fit, r.y * ed.fit, r.width * ed.fit, r.height * ed.fit)
            Repeater { model: 4
                Rectangle { required property int index; color: "#99000000"
                    x: index === 3 ? frameBox.v.right : 0; y: index === 0 ? 0 : index === 1 ? frameBox.v.bottom : frameBox.v.y
                    width: index < 2 ? frameBox.width : index === 2 ? frameBox.v.x : frameBox.width - frameBox.v.right
                    height: index === 0 ? frameBox.v.y : index === 1 ? frameBox.height - frameBox.v.bottom : frameBox.v.height } }
            Rectangle { x: frameBox.v.x; y: frameBox.v.y; width: frameBox.v.width; height: frameBox.v.height; color: "transparent"; border { width: 2; color: "#ffffff" }
                Repeater { model: 2; Rectangle { required property int index; x: parent.width * (index + 1) / 3; width: 1; height: parent.height; color: "#59ffffff" } }
                Repeater { model: 2; Rectangle { required property int index; y: parent.height * (index + 1) / 3; height: 1; width: parent.width; color: "#59ffffff" } } }
            MouseArea {
                anchors.fill: parent; anchors.margins: -24; hoverEnabled: true
                property var g: null
                function spot(e) { const x = e.x - 24, y = e.y - 24, b = frameBox.v, n = 22, l = Math.abs(x - b.x) < n, r = Math.abs(x - b.right) < n, t = Math.abs(y - b.y) < n, d = Math.abs(y - b.bottom) < n, ix = x > b.x - n && x < b.right + n, iy = y > b.y - n && y < b.bottom + n
                    return !ix || !iy ? "" : (t ? "t" : d ? "b" : "") + (l ? "l" : r ? "r" : "") || "in" }
                property string over: ""
                cursorShape: over === "tl" || over === "br" ? Qt.SizeFDiagCursor : over === "tr" || over === "bl" ? Qt.SizeBDiagCursor : over === "l" || over === "r" ? Qt.SizeHorCursor : over === "t" || over === "b" ? Qt.SizeVerCursor : over === "in" ? Qt.SizeAllCursor : Qt.CrossCursor
                onPressed: e => { const full = frameBox.r.width >= ed.pw && frameBox.r.height >= ed.ph, s = spot(e); g = { s: full && s === "in" || !s ? "new" : s, x: e.x, y: e.y, r: { x: frameBox.r.x, y: frameBox.r.y, width: frameBox.r.width, height: frameBox.r.height, right: frameBox.r.right, bottom: frameBox.r.bottom } } }
                onPositionChanged: e => {
                    if (!pressed) { over = spot(e); return }
                    const dx = (e.x - g.x) / ed.fit, dy = (e.y - g.y) / ed.fit, q = g.r, cl = (a, lo, hi) => Math.max(lo, Math.min(hi, a)), min = Math.min(16, ed.pw, ed.ph)
                    if (g.s === "in") { frameBox.r = Qt.rect(cl(q.x + dx, 0, ed.pw - q.width), cl(q.y + dy, 0, ed.ph - q.height), q.width, q.height); return }
                    if (g.s === "new") { const ax = cl((g.x - 24) / ed.fit, 0, ed.pw), ay = cl((g.y - 24) / ed.fit, 0, ed.ph), bx = cl((e.x - 24) / ed.fit, 0, ed.pw), by = cl((e.y - 24) / ed.fit, 0, ed.ph)
                        if (Math.abs(ax - bx) > min && Math.abs(ay - by) > min) frameBox.r = Qt.rect(Math.min(ax, bx), Math.min(ay, by), Math.abs(ax - bx), Math.abs(ay - by)); return }
                    let l = q.x, t = q.y, r = q.right, b = q.bottom
                    if (g.s.indexOf("l") >= 0) l = cl(l + dx, 0, r - min); if (g.s.indexOf("r") >= 0) r = cl(r + dx, l + min, ed.pw)
                    if (g.s[0] === "t") t = cl(t + dy, 0, b - min); if (g.s[0] === "b") b = cl(b + dy, t + min, ed.ph)
                    frameBox.r = Qt.rect(l, t, r - l, b - t)
                }
                onReleased: g = null
                onDoubleClicked: ed.pick("arrow")
            }
            Rectangle { x: frameBox.v.x + (frameBox.v.width - width) / 2; y: Math.min(frameBox.v.bottom + 10, frameBox.height + 8); width: sz.width + 24; height: 26; radius: 13; color: "#e6000000"
                Text { id: sz; anchors.centerIn: parent; text: Math.round(frameBox.r.width) + " × " + Math.round(frameBox.r.height); color: "#ffffff"; font { pixelSize: 12; bold: true } } }
        }
    }
    // межі позначки: текст рахуємо приблизно, решту точно
    TextMetrics { id: meter; font { family: Theme.face; bold: true } }
    function boxOf(o) {
        if (o.k === "text") { const l = o.t.split("\n"); let w = 0; meter.font.pixelSize = Math.max(8, o.w * 6); for (const s of l) { meter.text = s; w = Math.max(w, meter.advanceWidth) } return Qt.rect(o.x, o.y, w, l.length * meter.height) }
        return sizer.bounds(o)
    }
    ShotMark { id: sizer; visible: false; m: null }

    // ── панель ──
    Rectangle {
        id: bar
        anchors.horizontalCenter: parent.horizontalCenter; y: ed.shown ? parent.height - 96 : parent.height + 10
        Behavior on y { NumberAnimation { duration: 420 * Load.k; easing.type: ed.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 0.9 } }
        width: line.width + 24; height: 68; radius: 34; color: "#f2000000"; border { width: 1; color: "#26ffffff" }
        scale: Math.min(1, (parent.width - 24) / width)
        MouseArea { anchors.fill: parent }
        Row {
            id: line
            x: 12; y: 12; spacing: 6
            Item {
                width: kit.width; height: 44
                // плашка переїжджає до вибраного інструмента
                Rectangle { width: 44; height: 44; radius: 22; color: ed.cfg.color1; x: ed.tools.findIndex(t => t[0] === ed.tool) * 46; Behavior on x { NumberAnimation { duration: 300 * Load.k; easing.type: Load.back; easing.overshoot: 1 } } }
                Row { id: kit; spacing: 2
                    Repeater { model: ed.tools
                        Rectangle { id: tb; required property var modelData; readonly property bool on: ed.tool === modelData[0]
                            width: 44; height: 44; radius: 22; color: !on && tm.containsMouse ? "#2c2c2e" : "transparent"
                            scale: tm.pressed ? 0.86 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
                            Icon { anchors.centerIn: parent; width: 20; height: 20; name: tb.modelData[1]; tint: tb.on ? Theme.bg : "#ffffff" }
                            MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); ed.pick(tb.modelData[0]) } onContainsMouseChanged: tip.aim(containsMouse ? tb : null, tb.modelData[2], tb.modelData[3]) } } } }
            }
            Rectangle { width: 1; height: 28; y: 8; color: "#33ffffff" }
            Row { spacing: 2; y: 7
                Repeater { model: ed.hues
                    Item { id: hb; required property string modelData; readonly property bool on: String(ed.hue) === modelData; width: 30; height: 30
                        Rectangle { anchors.centerIn: parent; width: hb.on ? 28 : 20; height: width; radius: width / 2; color: "transparent"; border { width: 2; color: hb.on ? "#ffffff" : "transparent" } Behavior on width { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } } }
                        Rectangle { anchors.centerIn: parent; width: hm.containsMouse && !hb.on ? 22 : 18; height: width; radius: width / 2; color: hb.modelData; border { width: 1; color: "#4dffffff" } Behavior on width { NumberAnimation { duration: 140 } } }
                        MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); ed.paint(hb.modelData) } } } }
            }
            Rectangle { width: 1; height: 28; y: 8; color: "#33ffffff" }
            Row { spacing: 2; y: 4
                Repeater { model: [5, 9, 15]
                    Rectangle { id: wb; required property int modelData; required property int index; width: 36; height: 36; radius: 18; color: ed.thick === index ? "#3a3a3c" : wm.containsMouse ? "#1c1c1e" : "transparent"; Behavior on color { ColorAnimation { duration: 140 } }
                        Rectangle { anchors.centerIn: parent; width: wb.modelData; height: width; radius: width / 2; color: "#ffffff" }
                        MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); ed.thick = wb.index } onContainsMouseChanged: tip.aim(containsMouse ? wb : null, L.t("Товщина"), "[ ]") } } }
            }
            Rectangle { width: 1; height: 28; y: 8; color: "#33ffffff" }
            CapKey { id: ub; big: true; cfg: ed.cfg; icon: "mUndo"; opacity: ed.past.length ? 1 : 0.35; onClicked: ed.undo(); HoverHandler { onHoveredChanged: tip.aim(hovered ? ub : null, L.t("Скасувати"), "Ctrl + Z") } }
            CapKey { id: rb; big: true; cfg: ed.cfg; icon: "mRedo"; opacity: ed.next.length ? 1 : 0.35; onClicked: ed.redo(); HoverHandler { onHoveredChanged: tip.aim(hovered ? rb : null, L.t("Повернути"), "Ctrl + Y") } }
            Rectangle { width: 1; height: 28; y: 8; color: "#33ffffff" }
            CapKey { id: cb; big: true; cfg: ed.cfg; icon: "copy"; label: L.t("Копіювати"); onClicked: ed.save(false); HoverHandler { onHoveredChanged: tip.aim(hovered ? cb : null, L.t("Лише в буфер, без файлу"), "Ctrl + C") } }
            CapKey { id: sb; big: true; cfg: ed.cfg; icon: "check"; label: ed.tool === "crop" ? L.t("Обрізати") : L.t("Зберегти"); on: true; onClicked: ed.tool === "crop" ? ed.pick("arrow") : ed.save(true); HoverHandler { onHoveredChanged: tip.aim(hovered ? sb : null, ed.to ? L.t("Поверх цього ж файлу") : L.t("У теку знімків і в буфер"), "Enter") } }
            CapKey { big: true; cfg: ed.cfg; label: "✕"; onClicked: ed.leave() }
        }
    }
    // підказка над кнопкою
    Rectangle {
        id: tip
        property Item near: null
        property string word
        property string key
        function aim(o, w, k) { if (o) { near = o; word = w; key = k } else near = null }
        visible: opacity > 0; opacity: ed.sure || near && ed.shown ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } }
        width: tl.width + 26; height: 32; radius: 16; color: "#f2000000"; border { width: 1; color: ed.sure ? ed.cfg.color1 : "#26ffffff" }
        property real cx: ed.width / 2
        onNearChanged: if (near) cx = near.mapToItem(ed, near.width / 2, 0).x
        x: Math.max(12, Math.min(ed.width - width - 12, (ed.sure ? ed.width / 2 : cx) - width / 2)); y: bar.y - 42
        Row { id: tl; anchors.centerIn: parent; spacing: 8
            Text { text: ed.sure ? L.t("Закрити без збереження? Натисни ще раз") : tip.word; color: "#ffffff"; font { pixelSize: 13; bold: true } }
            Text { text: ed.sure ? "Esc" : tip.key; color: "#ffffff"; opacity: 0.5; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter } }
    }
}
