import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects

// віджети на столі; у режимі редактора те саме вікно показує й розкладку замка
PanelWindow {
    id: w
    property var cfg
    property var s
    property var h
    property bool edit: false
    property bool lock: false
    property var past: []       // { key, list } для Ctrl+Z
    signal changed(string key, var list)
    readonly property string key: lock ? "lockWidgets" : "widgets"
    function commit(list) { past = past.concat([{ key: key, list: cfg[key] }]).slice(-40); changed(key, list) }
    function undo() {
        if (!past.length) return
        const p = past[past.length - 1]
        past = past.slice(0, -1); lock = p.key === "lockWidgets"; changed(p.key, p.list)
    }
    // вікна заважали б: переходимо на порожній стіл, а після редагування вертаємось
    property int home: 0
    function clear() {
        const now = Hyprland.focusedWorkspace
        if (home || !now || now.id < 1 || !now.toplevels.values.length) return
        home = now.id
        Hyprland.dispatch('hl.dsp.focus({ workspace = "empty" })')
    }
    onEditChanged: if (!edit && home) { const n = home; home = 0; Hyprland.dispatch("hl.dsp.focus({ workspace = " + n + " })") }
    function start(onLock) { if (!onLock) clear(); lock = onLock === true; past = []; board.sel = ""; edit = true; keys.forceActiveFocus() }
    // перемикач у налаштуваннях: є хоч один, прибрати всі такі
    function toggle(type) {
        const list = WidgetKit.norm(cfg.widgets), rest = list.filter(o => o.type !== type)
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
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: edit ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: edit ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    // поза редактором кліки ловлять лише інтерактивні віджети
    mask: Region {
        item: w.edit ? keys : null
        HotZone { b: board.hot[0] ?? null } HotZone { b: board.hot[1] ?? null } HotZone { b: board.hot[2] ?? null } HotZone { b: board.hot[3] ?? null }
        HotZone { b: board.hot[4] ?? null } HotZone { b: board.hot[5] ?? null } HotZone { b: board.hot[6] ?? null } HotZone { b: board.hot[7] ?? null }
        HotZone { b: board.hot[8] ?? null } HotZone { b: board.hot[9] ?? null } HotZone { b: board.hot[10] ?? null } HotZone { b: board.hot[11] ?? null }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: ev => {
            if (!w.edit) return
            const ctrl = ev.modifiers & Qt.ControlModifier, step = ev.modifiers & Qt.ShiftModifier ? 1 : 10
            ev.accepted = true
            // скан-коди: працює в будь-якій розкладці
            if (ctrl && (ev.key === Qt.Key_Z || ev.nativeScanCode === 52)) w.undo()
            else if (ctrl && (ev.key === Qt.Key_D || ev.nativeScanCode === 40)) { if (editor.d) editor.copy() }
            else if (ev.key === Qt.Key_Escape) { if (board.sel) board.sel = ""; else w.edit = false }
            else if (ev.key === Qt.Key_Delete || ev.key === Qt.Key_Backspace) { const id = board.sel; board.sel = ""; if (id) board.remove(id) }
            else if (ev.key === Qt.Key_Tab) editor.folded = !editor.folded
            else if (ev.key === Qt.Key_Left) editor.nudge(-step, 0)
            else if (ev.key === Qt.Key_Right) editor.nudge(step, 0)
            else if (ev.key === Qt.Key_Up) editor.nudge(0, -step)
            else if (ev.key === Qt.Key_Down) editor.nudge(0, step)
            else ev.accepted = false
        }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: w.edit ? 0.45 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 260 } } }
        // замок: його шпалера й обриси того, що вже є на екрані
        Item {
            anchors.fill: parent; visible: w.edit && w.lock
            Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; source: w.edit && w.lock && (w.cfg.lockWall || w.cfg.wallpaper) ? "file://" + encodeURI(w.cfg.lockWall || w.cfg.wallpaper) : "" }
            Rectangle { anchors.fill: parent; color: "#0d0b14"; opacity: 0.45 }
            Column {
                visible: w.cfg.lockClock !== false; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.165; opacity: 0.6
                T { anchors.horizontalCenter: parent.horizontalCenter; color: "#ffffff"; text: L.loc.toString(w.s.now, "dddd, d MMMM"); font { pixelSize: 30; weight: Font.DemiBold } }
                T { anchors.horizontalCenter: parent.horizontalCenter; color: "#ffffff"; text: Qt.formatTime(w.s.now, "HH:mm"); font { pixelSize: 220; weight: Font.Light } }
            }
            Rectangle { x: 28; y: parent.height - 124; width: 390; height: 96; radius: 28; color: "#590d0b14"; border { width: 1; color: "#33ffffff" } T { anchors.centerIn: parent; color: "#ffffff"; opacity: 0.6; text: L.t("Тут плеєр замка") } }
            Rectangle { x: parent.width - 320; y: parent.height - 124; width: 292; height: 96; radius: 28; color: "#590d0b14"; border { width: 1; color: "#33ffffff" } T { anchors.centerIn: parent; color: "#ffffff"; opacity: 0.6; text: L.t("Тут кнопки живлення") } }
        }
        MouseArea { anchors.fill: parent; enabled: w.edit; onClicked: { board.sel = ""; keys.forceActiveFocus() } }

        WidgetBoard {
            id: board
            // гра чи відео на весь екран: стіл не видно, тож і не малюємо
            live: w.edit || !Hyprland.focusedWorkspace?.hasFullscreen
            anchors.fill: parent; cfg: w.cfg; s: w.s; h: w.h; edit: w.edit
            list: w.edit && w.lock ? w.cfg.lockWidgets : w.cfg.widgets
            onCommit: l => w.commit(l)
            onSelChanged: keys.forceActiveFocus()
        }
        WidgetEditor {
            id: editor
            anchors.fill: parent; cfg: w.cfg; s: w.s; h: w.h; board: board; open: w.edit; lock: w.lock; canUndo: w.past.length > 0
            onUndo: w.undo(); onClosed: w.edit = false
            onPlace: l => { board.sel = ""; w.lock = l; if (!l) w.clear() }
            onSend: d => {
                const to = w.lock ? "widgets" : "lockWidgets", list = WidgetKit.norm(w.cfg[to])
                const o = Object.assign({}, d, { id: d.type + "-" + Date.now().toString(36) })
                if (list.some(x => WidgetKit.hits(o, x, 0))) Object.assign(o, WidgetKit.spot(o, list, w.width, w.height))
                w.past = w.past.concat([{ key: to, list: w.cfg[to] }]); w.changed(to, list.concat(o)); w.s.say(w.lock ? "desk" : "lock", w.lock ? L.t("Додано на стіл") : L.t("Додано на замок"))
            }
        }
    }
}
