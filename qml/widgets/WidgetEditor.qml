import QtQuick
import qs.qml.core

// керування розкладкою: смужка кнопок угорі й бічна панель. Решта екрана вільна для самих віджетів
Item {
    id: e
    property var cfg
    property var s
    property var h
    property var board
    property bool open: false
    property bool lock: false
    property bool calm: false       // тягнуть частину екрана блокування: усе відступає
    property bool under: false      // вибрана частина стоїть там, де смужка
    property bool canUndo: false
    property bool canRedo: false
    property bool adding: false     // відкрито каталог
    property bool tuning: false     // відкрито всі налаштування вибраного
    property bool hidden: false     // Tab: сховати все й роздивитись
    property var ghost: null        // віджет, який тягнуть із каталогу
    signal undo()
    signal redo()
    signal send(var widget)         // скопіювати на інше поле
    signal closed()
    signal place(bool lock)
    signal browse()                 // відкрили каталог
    signal looksWanted()            // до готових виглядів у налаштуваннях
    signal leave()
    readonly property var d: board.sel ? board.find(board.sel) ?? null : null
    readonly property bool typing: panel.typing
    readonly property bool west: panel.west && panel.k > 0.01     // панель зайшла на лівий край
    onOpenChanged: { hidden = false; adding = false; tuning = false; more.open = false }
    onLockChanged: adding = false
    onAddingChanged: { if (adding) { hidden = false; browse() } panel.sync() }
    onTuningChanged: panel.sync()
    onHiddenChanged: { more.open = false; panel.sync() }
    onDChanged: {
        if (d) { hidden = false; more.open = false; if (adding && panel.covers(d)) adding = false }
        panel.sync()
    }

    // великі написи й хвиля задумані без картки
    function plain(type, look) { return ["clock/poster", "clock/big", "clock/left", "weather/big", "viz/wave"].indexOf(type + "/" + look) >= 0 }
    function add(type, look, x, y) {
        const o = { id: type + "-" + Date.now().toString(36), type: type, look: look, k: 1 }
        if (plain(type, look)) o.bare = true
        if (type === "viz" && look === "wave") { o.k = Math.min(2.5, width / WidgetKit.look(type, look)[2]) }
        const z = WidgetKit.size(o), at = x === undefined ? WidgetKit.spot(o, board.items, width - panel.width - 16, height) : { x: Math.round(x), y: Math.round(y) }
        at.x = Math.max(0, Math.min(width - z[0], at.x)); at.y = Math.max(0, Math.min(height - z[1], at.y))
        const kin = board.items.find(i => WidgetKit.ios(i.type) && i.paint)
        if (WidgetKit.ios(type) && kin) o.paint = kin.paint     // новий під колір решти
        board.commit(board.items.concat(Object.assign(o, at))); board.sel = o.id
    }
    function drop() { const id = d.id; board.sel = ""; board.remove(id) }
    // новий вигляд стає серединою туди ж, де був старий
    function wear(look) {
        const l = WidgetKit.type(d.type).looks, i = l.findIndex(x => x[0] === d.look), j = l.findIndex(x => x[0] === look), a = WidgetKit.size(d)
        if (i === j) return
        const box = board.boxOf(d.id); if (box) box.dir = j > i ? 1 : -1
        const k = Math.min(d.k, width / l[j][2], height / l[j][3]), z = [l[j][2] * k, l[j][3] * k]
        board.patch(d.id, { look: look, k: k, x: Math.round(Math.max(0, Math.min(d.x + (a[0] - z[0]) / 2, width - z[0]))), y: Math.round(Math.max(0, Math.min(d.y + (a[1] - z[1]) / 2, height - z[1]))) })
    }
    function copy() { const o = Object.assign({}, d, { id: d.type + "-" + Date.now().toString(36) }); Object.assign(o, WidgetKit.spot(o, board.items, width, height)); board.commit(board.items.concat(o)); board.sel = o.id }
    function nudge(dx, dy) { if (!d) return; const z = WidgetKit.size(d); board.patch(d.id, { x: Math.max(0, Math.min(width - z[0], d.x + dx)), y: Math.max(0, Math.min(height - z[1], d.y + dy)) }) }


    // порожній стіл: підказуємо, з чого почати
    Column {
        anchors.centerIn: parent; spacing: 16; visible: opacity > 0
        opacity: e.open && !e.lock && !e.adding && !e.hidden && !e.ghost && !e.board.items.length ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 * Load.k } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Тут поки порожньо"); color: "#ffffff"; font { family: Theme.display; pixelSize: 34; weight: 700 } }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
            EditKnob { cfg: e.cfg; on: true; label: "+  " + L.t("Додати віджет"); onClicked: e.adding = true }
            EditKnob { cfg: e.cfg; label: L.t("Готові вигляди"); onClicked: e.looksWanted() }
            EditKnob { visible: e.canUndo; cfg: e.cfg; label: L.t("Скасувати"); onClicked: e.undo() } }
    }

    // ── смужка вгорі ──
    Rectangle {
        id: bar
        // вибране стоїть під смужкою: вона переїжджає вниз
        readonly property bool low: { const o = e.d; if (!o || e.lock && e.under) return e.lock && e.under; const z = WidgetKit.size(o); return o.y < 72 && o.x < x + width && o.x + z[0] > x }
        property bool sunk: false
        onLowChanged: if (!e.board.held) sunk = low
        Connections { target: e.board; function onHeldChanged() { if (!e.board.held) bar.sunk = bar.low } }
        property real k: e.open && !e.hidden ? 1 : 0
        Behavior on k { NumberAnimation { duration: 360 * Load.k; easing.type: Easing.OutCubic } }
        visible: k > 0.01; opacity: (e.board.moving || e.calm || e.ghost ? 0 : 1) * k; Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
        readonly property real fit: Math.min(1, (e.width - 24) / width)
        scale: fit; transformOrigin: sunk ? Item.Bottom : Item.Top
        anchors.horizontalCenter: parent.horizontalCenter
        width: row.width + 16; height: 52; radius: 26; color: "#000000"; border { width: 1; color: "#26ffffff" }
        y: sunk ? e.height - (height + 10) * k : -height + (height + 4) * k   // рівно поверх острова
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: {} }
        Row {
            id: row
            x: 8; y: 8; spacing: 6
            // де редагуємо
            Rectangle { width: seg.width; height: 36; radius: 18; color: "#1c1c1e"
                Row { id: seg
                    EditKnob { cfg: e.cfg; label: L.t("Робочий стіл"); on: !e.lock; onClicked: if (e.lock) e.place(false) }
                    EditKnob { cfg: e.cfg; label: L.t("Екран блокування"); on: e.lock; onClicked: if (!e.lock) e.place(true) } } }
            Item { width: 9; height: 36 }
            EditKnob { cfg: e.cfg; label: "+  " + L.t("Додати віджет"); on: panel.on && panel.mode === "add"; onClicked: { const was = panel.on && panel.mode === "add"; e.tuning = false; e.board.sel = ""; e.adding = !was } }
            EditKnob { cfg: e.cfg; label: L.t("Готові вигляди"); onClicked: e.looksWanted() }
            Item { width: 9; height: 36 }
            EditKnob { cfg: e.cfg; low: !bar.sunk; icon: "back"; tip: L.t("Скасувати, Ctrl+Z"); opacity: e.canUndo ? 1 : 0.35; onClicked: e.undo() }
            EditKnob { cfg: e.cfg; low: !bar.sunk; icon: "arrow"; tip: L.t("Повернути, Ctrl+Y"); opacity: e.canRedo ? 1 : 0.35; onClicked: e.redo() }
            EditKnob { id: dots; cfg: e.cfg; label: L.t("Ще"); on: more.open; onClicked: more.open = !more.open }
            Item { width: 9; height: 36 }
            EditKnob { cfg: e.cfg; label: L.t("Готово"); on: true; onClicked: e.closed() }
        }
    }
    MouseArea { anchors.fill: parent; z: 8; enabled: more.open; visible: enabled; acceptedButtons: Qt.AllButtons; onPressed: more.open = false; onWheel: {} }
    EditMenu {
        id: more
        z: 9
        cfg: e.cfg
        x: Math.round(Math.min(e.width - width - 12, bar.x + bar.width / 2 + (8 + dots.x + dots.width / 2 - bar.width / 2) * bar.fit - width / 2)); y: bar.sunk ? bar.y - height - 8 : bar.y + bar.height * bar.fit + 8
        rows: [["grid", L.t("Розкласти рівно"), "", "tidy"], ["eye", L.t("Сховати панелі"), "Tab", "hide"]].concat(e.board.items.length ? [["trash", L.t("Прибрати всі"), "", "clear", true]] : [])
        onPicked: what => {
            if (what === "tidy") e.board.commit(WidgetKit.tidy(e.board.items, e.width, e.height))
            else if (what === "hide") e.hidden = true
            else { e.board.sel = ""; e.board.commit([]) }
        }
    }

    // ── кнопки біля вибраного віджета ──
    EditBubble {
        id: bubble
        cfg: e.cfg; board: e.board; d: e.d
        shown: e.open && !e.hidden && !e.board.held && !e.ghost && !e.calm && !(panel.on && panel.mode === "edit")
        east: panel.on && !panel.west ? panel.width + 16 : 0; west: panel.on && panel.west ? panel.width + 16 : 0
        onLook: l => e.wear(l)
        onTune: { e.adding = false; e.tuning = true }
        onCopy: e.copy()
        onRemove: e.drop()
    }

    // ── поки віджет тягнуть: сюди, щоб прибрати ──
    Rectangle {
        id: bin
        readonly property bool on: e.open && e.board.moving
        readonly property bool hot: on && e.board.binned
        property real k: on ? 1 : 0
        Behavior on k { NumberAnimation { duration: 240 * Load.k; easing.type: Easing.OutCubic } }
        visible: k > 0.01; opacity: k; anchors.horizontalCenter: parent.horizontalCenter; y: e.height - (height + 18) * k
        width: bt.implicitWidth + 74; height: 52; radius: 26; color: hot ? "#d9485f" : "#e6000000"; border { width: 1; color: hot ? "#ffffff" : "#40ffffff" }
        Behavior on color { ColorAnimation { duration: 140 } }
        scale: hot ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
        onXChanged: e.board.bin = Qt.rect(x, e.height - height - 18, width, height)
        onWidthChanged: e.board.bin = Qt.rect(x, e.height - height - 18, width, height)
        Icon { x: 22; anchors.verticalCenter: parent.verticalCenter; width: 19; height: 19; name: "trash"; tint: "#ffffff" }
        Text { id: bt; x: 52; anchors.verticalCenter: parent.verticalCenter; text: bin.hot ? L.t("Відпусти, щоб прибрати") : L.t("Перетягни сюди, щоб прибрати"); color: "#ffffff"; font { pixelSize: 14; bold: true } }
    }

    // ── панель збоку: з того краю, де не заважає вибраному віджету ──
    WidgetPanel {
        id: panel
        property bool west: false
        property real k: on && !e.board.moving && !e.ghost && !e.calm ? 1 : 0
        Behavior on k { NumberAnimation { duration: 340 * Load.k; easing.type: Easing.OutCubic } }
        function covers(o) { return !west && o.x + WidgetKit.size(o)[0] > e.width - width - 16 }
        function side() {
            if (!e.d || e.adding) return false
            const x = e.d.x, r = x + WidgetKit.size(e.d)[0], w = width + 24
            return r > e.width - w && x >= w
        }
        // поки віджет тримають, нічого не відкриваємо: він може поїхати далі
        function sync() {
            const want = e.open && !e.hidden && (e.adding || !!e.d && e.tuning)
            if (!want) { on = false; return }
            if (e.board.held) return
            if (side() !== west) { if (k > 0.1) { on = false; swap.restart(); return } west = side() }
            if (!on) Turn.rest(360)
            on = true
        }
        Timer { id: swap; interval: 260; onTriggered: { panel.west = panel.side(); panel.sync() } }
        Connections { target: e.board; function onHeldChanged() { panel.sync() } }
        Connections { target: e; function onOpenChanged() { panel.sync() } }
        visible: k > 0.01 || !!e.ghost; opacity: Math.min(1, k * 1.6)     // схована панель віддала б мишу, і тягнути стало б нічим
        x: west ? -width + (width + 16) * k : e.width - (width + 16) * k; y: 68; room: e.height - 84
        cfg: e.cfg; s: e.s; h: e.h; board: e.board; lock: e.lock; d: e.d; adding: e.adding; tuning: e.tuning
        onAdd: (t, l) => e.add(t, l)
        onLook: l => e.wear(l)
        onCopy: e.copy()
        onSend: e.send(e.d)
        onRemove: e.drop()
        onBack: { e.board.sel = ""; e.tuning = false; e.adding = true }
        onClosed: { e.tuning = false; e.adding = false }
        onLeave: e.leave()
        onPulled: (o, at) => {
            if (!e.ghost) { const wave = o.type === "viz" && o.look === "wave", k = wave ? e.width / o.w : 1; e.ghost = { type: o.type, look: o.look, w: o.w * k, h: o.h * k, k: k, bare: e.plain(o.type, o.look) } }
            const q = mapToItem(e, at.x, at.y)
            shade.x = Math.max(0, Math.min(e.width - e.ghost.w, q.x - e.ghost.w / 2)); shade.y = Math.max(0, Math.min(e.height - e.ghost.h, q.y - e.ghost.h / 2))
            e.board.snap(shade)
        }
        onDropped: done => { const g = e.ghost; e.ghost = null; e.board.guideX = -1; e.board.guideY = -1; if (g && done) e.add(g.type, g.look, shade.x, shade.y) }
    }

    // підказка, поки нічого не вибрано
    Rectangle {
        id: hint
        readonly property bool on: e.open && !e.lock && !e.board.moving && e.board.items.length > 0
        anchors.horizontalCenter: parent.horizontalCenter; y: e.height - height - 18; width: ht.implicitWidth + 36; height: 38; radius: 19; color: "#e6000000"; border { width: 1; color: "#26ffffff" }
        opacity: on && !e.d && !e.adding && !e.hidden ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 300 * Load.k } }
        Text { id: ht; anchors.centerIn: parent; color: "#ccffffff"; font.pixelSize: 13; text: L.t("Клацни віджет, щоб змінити його. Потягни, щоб пересунути. Коліщатко міняє розмір") }
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: Math.max(260, st.implicitWidth + 40); height: 42; radius: 21; color: sm.containsMouse ? "#2c2c2e" : "#000000"; visible: e.open && e.hidden
        Text { id: st; anchors.centerIn: parent; text: L.t("Показати панелі, Tab"); color: "#ffffff"; font.pixelSize: 13 }
        MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: e.hidden = false }
    }
    WidgetFace { id: shade; visible: !!e.ghost; cfg: e.cfg; s: e.s; h: e.h; d: e.ghost ?? ({ type: "logo", look: "mark" }); k: e.ghost?.k ?? 1; opacity: 0.85; live: false }
}
