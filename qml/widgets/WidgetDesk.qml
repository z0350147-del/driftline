import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import qs.qml.core
import qs.qml.lock

// віджети на столі; у режимі редактора те саме вікно показує й розкладку замка
PanelWindow {
    id: w
    property var cfg
    property var s
    property var h
    property bool edit: false
    property bool lock: false
    property int scene: 0       // замок: 0 перший екран, 1 екран пароля
    property var past: []       // { key, list, also } для Ctrl+Z; also: друга зміна тим самим кроком
    property var next: []       // скасоване, для Ctrl+Y
    signal changed(string key, var list)
    signal menu(real x, real y, var widget)     // права кнопка по столу
    signal looksWanted(bool lock)
    readonly property string key: lock ? "lockWidgets" : "widgets"
    // дрібні кроки підряд (коліщатко, повзунок, стрілки) скасовуються разом
    property real stamp: 0
    // розкладка саме під цей екран: монітор могли змінити
    function laid(what) { return what === "widgets" ? WidgetKit.fit(cfg.widgets, cfg.deskSize, width, height) : what === "lockWidgets" ? WidgetKit.fit(cfg.lockWidgets, cfg.lockSize, width, height) : cfg[what] }
    Timer { running: w.backingWindowVisible && !w.s.booting && !(w.cfg.deskSize?.length === 2 && w.cfg.lockSize?.length === 2); interval: 3000
        onTriggered: { for (const k of ["deskSize", "lockSize"]) if (w.cfg[k]?.length !== 2) w.changed(k, [w.width, w.height]) } }
    function keep(what, size) {
        const t = Date.now(), p = past[past.length - 1], same = p && p.key === what && p.size === size && t - stamp < 450
        stamp = t; next = []
        if (!same) past = past.concat([{ key: what, list: laid(what), size: size }]).slice(-60)
    }
    function commit(list) { keep(key, list.length); changed(key, list) }
    function shape(look) { keep("lockLook", parts.sel); changed("lockLook", look) }
    function step(from, to) {
        if (!w[from].length) return
        const p = w[from][w[from].length - 1]
        w[from] = w[from].slice(0, -1); w[to] = w[to].concat([{ key: p.key, list: laid(p.key) }]); stamp = 0
        lock = p.key !== "widgets"; if (p.key === "lockLook") board.sel = ""
        changed(p.key, p.list)
    }
    function undo() { step("past", "next") }
    function redo() { step("next", "past") }
    // вікна заважали б: переходимо на порожній стіл, а після редагування вертаємось
    property int home: 0
    // стіл міняємо на тому моніторі, де віджети
    function aim() { if (Wm.focusedMonitor?.name !== Screens.home.name) Wm.output(Screens.home.name) }
    function clear() {
        const now = Screens.space
        if (home || !now || now.id < 1 && !Wm.loose || !now.toplevels.values.length) return
        home = Math.max(1, now.id)
        aim(); Wm.empty()
    }
    onEditChanged: {
        if (edit) return
        lock = false; board.sel = ""; parts.sel = ""
        if (home) { const n = home; home = 0; aim(); Wm.back(n) }
    }
    function start(onLock, id) { if (!onLock) clear(); lock = onLock === true; past = []; next = []; board.sel = ""; parts.sel = ""; scene = 0; edit = true; if (id) { board.sel = id; editor.tuning = true } keys.forceActiveFocus() }
    function drop(id) { board.remove(id) }
    // перемикач у налаштуваннях: є хоч один, прибрати всі такі
    function toggle(type) {
        const list = WidgetKit.norm(laid("widgets")), rest = list.filter(o => o.type !== type)
        if (rest.length < list.length) { changed("widgets", rest); return }
        const o = { id: type + "-" + Date.now().toString(36), type: type, k: 1 }
        changed("widgets", rest.concat(Object.assign(o, WidgetKit.spot(o, rest, width, height))))
    }
    IpcHandler {
        target: "widgets"
        function edit(): void { if (w.edit) w.edit = false; else w.start(false) }
        function editLock(): void { if (w.edit) w.edit = false; else w.start(true) }
    }

    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: Screens.over
    WlrLayershell.layer: edit ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: edit ? WlrKeyboardFocus.Exclusive : board.wants ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    // права кнопка по столу відкриває меню; коли його вимкнено, кліки ловлять лише інтерактивні віджети
    readonly property bool menuOn: cfg.deskMenu && !s.booting
    mask: Region {
        item: w.edit || w.menuOn ? keys : null
        HotZone { b: board.hot[0] ?? null } HotZone { b: board.hot[1] ?? null } HotZone { b: board.hot[2] ?? null } HotZone { b: board.hot[3] ?? null }
        HotZone { b: board.hot[4] ?? null } HotZone { b: board.hot[5] ?? null } HotZone { b: board.hot[6] ?? null } HotZone { b: board.hot[7] ?? null }
        HotZone { b: board.hot[8] ?? null } HotZone { b: board.hot[9] ?? null } HotZone { b: board.hot[10] ?? null } HotZone { b: board.hot[11] ?? null }
        HotZone { b: board.hot[12] ?? null } HotZone { b: board.hot[13] ?? null } HotZone { b: board.hot[14] ?? null } HotZone { b: board.hot[15] ?? null }
        HotZone { b: board.hot[16] ?? null } HotZone { b: board.hot[17] ?? null } HotZone { b: board.hot[18] ?? null } HotZone { b: board.hot[19] ?? null }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: ev => {
            if (!w.edit || editor.typing || lockBar.typing) return
            const ctrl = ev.modifiers & Qt.ControlModifier, step = ev.modifiers & Qt.ShiftModifier ? 1 : 10
            ev.accepted = true
            // скан-коди: працює в будь-якій розкладці
            if (ctrl && (ev.key === Qt.Key_Y || ev.nativeScanCode === 29 || ev.modifiers & Qt.ShiftModifier && (ev.key === Qt.Key_Z || ev.nativeScanCode === 52))) w.redo()
            else if (ctrl && (ev.key === Qt.Key_Z || ev.nativeScanCode === 52)) w.undo()
            else if (ctrl && (ev.key === Qt.Key_D || ev.nativeScanCode === 40)) { if (editor.d) editor.copy() }
            else if (parts.sel && ev.key === Qt.Key_Escape) parts.sel = ""
            else if (parts.sel && (ev.key === Qt.Key_Delete || ev.key === Qt.Key_Backspace)) { if (!LockKit.part(parts.sel).need) parts.patch(parts.sel, { hide: true }) }
            else if (parts.sel && ev.key === Qt.Key_Left) parts.nudge(-step, 0)
            else if (parts.sel && ev.key === Qt.Key_Right) parts.nudge(step, 0)
            else if (parts.sel && ev.key === Qt.Key_Up) parts.nudge(0, -step)
            else if (parts.sel && ev.key === Qt.Key_Down) parts.nudge(0, step)
            else if (ev.key === Qt.Key_Escape) { if (editor.hidden) editor.hidden = false; else if (editor.tuning) editor.tuning = false; else if (board.sel || editor.adding) { board.sel = ""; editor.adding = false } else w.edit = false }
            else if (ev.key === Qt.Key_Delete || ev.key === Qt.Key_Backspace) { if (editor.d) editor.drop() }
            else if (ev.key === Qt.Key_Tab) editor.hidden = !editor.hidden
            else if (ev.key === Qt.Key_Left) editor.nudge(-step, 0)
            else if (ev.key === Qt.Key_Right) editor.nudge(step, 0)
            else if (ev.key === Qt.Key_Up) editor.nudge(0, -step)
            else if (ev.key === Qt.Key_Down) editor.nudge(0, step)
            else ev.accepted = false
        }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: w.edit ? 0.45 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 260 * Load.k } } }
        // замок: його шпалера, а поверх справжні частини, які можна рухати
        Item {
            anchors.fill: parent; visible: w.edit && w.lock
            Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; source: w.edit && w.lock && (w.cfg.lockWall || w.cfg.wallpaper) ? "file://" + encodeURI(w.cfg.lockWall || w.cfg.wallpaper).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
            Rectangle { anchors.fill: parent; color: "#0d0b14"; opacity: 0.45 * (w.cfg.lockDim ?? 1) }
        }
        MouseArea { anchors.fill: parent; enabled: w.edit; onClicked: { board.sel = ""; parts.sel = ""; editor.adding = false; editor.tuning = false; keys.forceActiveFocus() } }
        MouseArea { anchors.fill: parent; enabled: !w.edit && w.menuOn; acceptedButtons: Qt.RightButton; onClicked: ev => { const d = board.under(ev.x, ev.y); w.menu(ev.x, ev.y, d ? { id: d.id, type: d.type } : null) } }
        LockParts {
            id: parts
            anchors.fill: parent; visible: w.edit && w.lock; live: visible; edit: w.edit; scene: w.scene
            src: w.cfg; cfg: w.cfg; s: w.s
            onCommit: l => w.shape(l)
            onSelChanged: { if (sel) { board.sel = ""; editor.adding = false } keys.forceActiveFocus() }
        }

        WidgetBoard {
            id: board
            // гра чи відео на весь екран: стіл не видно, тож і не малюємо
            live: w.edit || !Screens.covered
            anchors.fill: parent; cfg: w.cfg; s: w.s; h: w.h; edit: w.edit; frosted: WidgetKit.frosty(w.cfg, list) && !(w.edit && w.lock)
            list: w.laid(w.edit && w.lock ? "lockWidgets" : "widgets")
            onCommit: l => w.commit(l)
            onAsked: { editor.adding = false; editor.tuning = true }
            // на екрані пароля віджетів немає
            visible: !(w.edit && w.lock && w.scene === 1)
            onSelChanged: { if (sel) parts.sel = ""; keys.forceActiveFocus() }
        }
        ShotMaker { cfg: w.cfg; s: w.s; h: w.h; may: !w.edit && !Load.tight && !w.s.booting && !w.s.locked && !Screens.covered }
        LockBar { id: lockBar; anchors.fill: parent; cfg: w.cfg; parts: parts; open: w.edit && w.lock && !editor.hidden; away: editor.west; onScenePicked: n => { board.sel = ""; editor.adding = false; w.scene = n } onLeave: keys.forceActiveFocus() }
        WidgetEditor {
            id: editor
            anchors.fill: parent; cfg: w.cfg; s: w.s; h: w.h; board: board; open: w.edit; lock: w.lock; calm: parts.moving; canUndo: w.past.length > 0; canRedo: w.next.length > 0
            under: { const a = parts.sel ? parts.at(parts.sel) : null; return !!a && a.y - a.h * a.k / 2 < 72 && a.x > width * 0.2 && a.x < width * 0.8 }
            onUndo: w.undo(); onRedo: w.redo(); onLeave: keys.forceActiveFocus(); onLooksWanted: { const l = w.lock; w.edit = false; w.looksWanted(l) }
            onClosed: w.edit = false
            onBrowse: { parts.sel = ""; w.scene = 0 }
            onPlace: l => { board.sel = ""; editor.tuning = false; parts.sel = ""; w.scene = 0; w.lock = l; if (!l) w.clear() }
            onSend: d => {
                const to = w.lock ? "widgets" : "lockWidgets", list = WidgetKit.norm(w.laid(to))
                const o = Object.assign({}, d, { id: d.type + "-" + Date.now().toString(36) })
                if (list.some(x => WidgetKit.hits(o, x, 0))) Object.assign(o, WidgetKit.spot(o, list, w.width, w.height))
                w.keep(to, "send"); w.changed(to, list.concat(o)); w.s.say(w.lock ? "desk" : "lock", w.lock ? L.t("Додано на робочий стіл") : L.t("Додано на екран блокування"))
            }
        }
    }
}
