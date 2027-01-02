import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// пошук шпалер в інтернеті: сітка знайденого, клац завантажує на ПК. Шукає wallweb.py (Wallhaven і Wikimedia, без ключів)
Rectangle {
    id: w
    property var cfg
    property string folder
    property bool on: false
    property string query: ""
    property int page: 1
    property bool more: false
    property string bad: ""
    property string taking: ""          // що завантажується
    property real part: 0
    signal saved(string path)
    readonly property bool busy: seek.running
    visible: opacity > 0; enabled: on
    radius: 32; color: Theme.alt("#f2000000", Qt.alpha(Theme.bg, 0.97))
    Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
    scale: on ? 1 : 0.97; Behavior on scale { NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }

    function find(q) {
        q = q.trim(); if (!q || on && q === query && (busy || found.count)) return
        query = q; page = 1; found.clear(); on = true; ask()
    }
    function ask() { bad = ""; more = false; seek.running = false; seek.command = ["setpriv", "--pdeathsig", "TERM", "python3", Quickshell.shellPath("scripts/wallweb.py"), "find", Tongue.of(cfg), String(page), query]; go.restart() }
    function next() { if (busy || !more || found.count > 400) return; page++; ask() }
    function shut() { on = false; go.stop(); seek.running = false; take.running = false; taking = "" }
    function load(o) { if (taking) return; taking = o.id; part = 0; bad = ""; take.command = ["setpriv", "--pdeathsig", "TERM", "python3", Quickshell.shellPath("scripts/wallweb.py"), "get", folder, query + " " + o.id, o.url]; take.running = true }
    Timer { id: go; interval: 30; onTriggered: { if (seek.running) { restart(); return } seek.running = true } }
    ListModel { id: found }
    Process {
        id: seek
        stdout: SplitParser { onRead: l => {
            let o; try { o = JSON.parse(l) } catch (e) { return }
            if (o.bad) { if (!found.count) w.bad = L.t("Не вдалося з’єднатися. Перевір інтернет і спробуй ще"); return }
            if (o.end !== undefined) { w.more = !o.end; return }
            for (let i = 0; i < found.count; i++) if (found.get(i).id === o.id) return
            found.append({ id: o.id, pic: o.pic, url: o.url, by: o.by, size: o.w + " × " + o.h, sharp: o.w >= 3800 ? "4K" : o.w >= 2500 ? "2K" : "" })
        } }
    }
    Process {
        id: take
        stdout: SplitParser { onRead: l => {
            if (l.startsWith("p ")) w.part = Number(l.slice(2))
            else if (l.startsWith("ok ")) { const f = l.slice(3); w.taking = ""; Sfx.play("on"); w.saved(f) }
            else if (l === "bad") { w.taking = ""; w.bad = L.t("Ця шпалера не завантажилась, вибери іншу") }
        } }
        onExited: if (w.taking) { w.taking = ""; w.bad = L.t("Не вдалося зберегти в теку шпалер") }
    }
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onWheel: e => e.accepted = true }

    T { x: 28; y: 20; text: "«" + w.query + "»"; width: 500; font { pixelSize: 18; bold: true } }
    T { anchors { right: parent.right; rightMargin: 28 } y: 24; text: w.bad || (w.busy ? L.t("Шукаю…") : found.count ? L.t("Клацни, щоб завантажити") : ""); color: w.bad ? w.cfg.color1 : Theme.text; opacity: w.bad ? 1 : 0.6 }
    GridView {
        id: grid
        x: 20; y: 58; width: parent.width - 40; height: parent.height - 74; clip: true; boundsBehavior: Flickable.StopAtBounds
        readonly property int cols: Math.max(2, Math.round(width / 300))
        cellWidth: Math.floor(width / cols); cellHeight: Math.round(cellWidth * 0.6); cacheBuffer: 600
        model: found
        onContentYChanged: if (contentY > contentHeight - height * 2) w.next()
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 } NumberAnimation { property: "scale"; from: 0.9; to: 1; duration: 320; easing.type: Easing.OutCubic } }
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => { const lim = Math.max(0, grid.contentHeight - grid.height); slide.to = Math.max(0, Math.min(lim, (slide.running ? slide.to : grid.contentY) - e.angleDelta.y / 120 * grid.cellHeight)); slide.restart() } }
        NumberAnimation { id: slide; target: grid; property: "contentY"; duration: 240; easing.type: Easing.OutCubic }
        delegate: Item {
            id: cell
            required property int index
            required property string id
            required property string pic
            required property string url
            required property string by
            required property string size
            required property string sharp
            readonly property bool mine: w.taking === cell.id
            width: grid.cellWidth; height: grid.cellHeight
            ClippingRectangle {
                anchors { fill: parent; margins: 6 } radius: 18; color: Theme.fade(0.08)
                scale: cm.pressed ? 0.97 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
                opacity: w.taking && !cell.mine ? 0.4 : 1; Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
                Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 640; source: "file://" + cell.pic; scale: cm.containsMouse || cell.mine ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: 420 * Load.k; easing.type: Easing.OutCubic } } }
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 54; opacity: cm.containsMouse && !cell.mine ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
                    gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#cc000000" } }
                    T { x: 14; y: 28; text: cell.size; color: "#ffffff"; font { pixelSize: 12; bold: true } }
                    T { anchors { right: parent.right; rightMargin: 14 } y: 28; text: cell.by; color: "#ffffff"; opacity: 0.75; font.pixelSize: 12 } }
                Rectangle { visible: cell.sharp !== ""; x: 10; y: 10; width: 32; height: 20; radius: 10; color: "#a6000000"; T { anchors.centerIn: parent; text: cell.sharp; color: "#ffffff"; font { pixelSize: 11; bold: true } } }
                Rectangle { visible: cell.mine; anchors.fill: parent; color: "#99000000"
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.6; height: 8; radius: 4; color: "#40ffffff"
                        Rectangle { width: Math.max(8, parent.width * w.part); height: 8; radius: 4; color: w.cfg.color1; Behavior on width { NumberAnimation { duration: 200 * Load.k } } } }
                    T { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + 12; text: L.t("Завантажую") + " " + Math.round(w.part * 100) + "%"; color: "#ffffff"; font.pixelSize: 12 } }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); w.load(cell) } }
            }
        }
    }
    // перші секунди: порожні картки м'яко мерехтять
    Grid {
        visible: w.busy && !found.count; x: 20; y: 58; columns: grid.cols
        Repeater { model: w.busy && !found.count ? grid.cols * 3 : 0
            Item { id: sk; required property int index; width: grid.cellWidth; height: grid.cellHeight
                visible: y + height < grid.height + 20
                Rectangle { anchors { fill: parent; margins: 6 } radius: 18; color: Theme.text; opacity: 0.05
                    SequentialAnimation on opacity { running: w.on; loops: Animation.Infinite; PauseAnimation { duration: sk.index * 50 } NumberAnimation { to: 0.13; duration: 500 } NumberAnimation { to: 0.05; duration: 600 } PauseAnimation { duration: 600 - Math.min(600, sk.index * 50) } } } } }
    }
    T { visible: !w.busy && !found.count && !w.bad && w.on; anchors.centerIn: parent; text: L.t("Нічого не знайшлось. Спробуй інше слово"); opacity: 0.6; font.pixelSize: 15 }
}
