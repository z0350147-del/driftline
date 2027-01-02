import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import qs.qml.core

Item {
    id: v
    property var cfg
    property bool active: false
    property var items: []
    property int kind: 0        // 0 усе, 1 текст, 2 зображення
    property bool armed: false  // «очистити» питає двічі
    signal closed()
    signal copied()
    // мініатюри тимчасові: лише в пам'яті й лише поки вікно відкрите
    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/driftline-clip"
    readonly property var found: {
        const q = input.text.trim().toLowerCase()
        return items.filter(i => (kind === 0 || (kind === 2) === i.image) && (!q || i.text.toLowerCase().includes(q)))
    }
    function start() { input.text = ""; kind = 0; armed = false; input.forceActiveFocus(); lister.running = true }
    function copy(i) {
        if (!i) return
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", i.id])
        v.copied()
    }
    function drop(i) {
        if (!i) return
        const at = list.currentIndex
        Quickshell.execDetached(["sh", "-c", `printf '%s\\t' "$1" | cliphist delete`, "sh", i.id])
        items = items.filter(x => x.id !== i.id)
        list.currentIndex = Math.max(0, Math.min(at, found.length - 1))
    }
    onActiveChanged: if (!active) Quickshell.execDetached(["rm", "-rf", "--", dir])
    Timer { interval: 2500; running: v.armed; onTriggered: v.armed = false }
    Process {
        id: lister
        command: ["sh", "-c", 'mkdir -p -m 700 "$1"; cliphist list', "sh", v.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                v.items = text.split("\n").filter(l => l).map(l => {
                    const n = l.indexOf("\t"), body = l.slice(n + 1)
                    const m = body.match(/^\[\[ binary data (\S+ \S+) (\w+) (\d+)x(\d+) \]\]$/)
                    return m ? { id: l.slice(0, n), image: true, text: L.t("Зображення ") + m[3] + "×" + m[4], sub: m[2].toUpperCase() + ", " + m[1].replace("KiB", L.t("КБ")).replace("MiB", L.t("МБ")) }
                             : { id: l.slice(0, n), image: false, text: body.trim(), sub: "" }
                })
                list.currentIndex = 0
            }
        }
    }

    Icon { x: 20; y: 20; name: "clip"; tint: v.cfg.accent }
    TextInput {
        font.family: Theme.face
        KeySound {}
        id: input
        x: 52; y: 18; width: parent.width - 72
        color: v.cfg.textColor; font.pixelSize: 20; clip: true; focus: true
        onTextChanged: list.currentIndex = 0
        Keys.onEscapePressed: v.closed()
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onTabPressed: { v.kind = (v.kind + 1) % 3; list.currentIndex = 0 }
        Keys.onDeletePressed: v.drop(v.found[list.currentIndex])
        onAccepted: v.copy(v.found[list.currentIndex])
        T { visible: !input.text; text: L.t("Шукати в буфері"); opacity: 0.5; font: input.font }
    }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool on: false
        signal clicked()
        width: lb.implicitWidth + 28; height: 30; radius: 15
        color: on ? v.cfg.accent : Theme.fade(pm.containsMouse ? 0.16 : 0.08)
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        T { id: lb; anchors.centerIn: parent; text: pill.label; color: pill.on ? Theme.bg : Theme.text; font.bold: pill.on }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); pill.clicked() } }
    }
    Row {
        x: 16; y: 56; spacing: 6
        Repeater {
            model: [L.t("Усе"), L.t("Текст"), L.t("Зображення")]
            Pill { required property string modelData; required property int index; label: modelData; on: v.kind === index; onClicked: { v.kind = index; list.currentIndex = 0 } }
        }
    }
    Pill {
        anchors.right: parent.right; anchors.rightMargin: 16; y: 56; visible: v.items.length > 0
        label: v.armed ? L.t("Точно видалити все?") : L.t("Очистити"); on: v.armed
        onClicked: { if (v.armed) { Quickshell.execDetached(["cliphist", "wipe"]); v.items = [] } v.armed = !v.armed }
    }
    T { anchors.centerIn: parent; visible: v.found.length === 0; text: input.text ? L.t("Нічого не знайдено") : L.t("Тут поки порожньо"); opacity: 0.5 }
    ListView {
        id: list
        anchors { fill: parent; topMargin: 96; bottomMargin: 36; leftMargin: 10; rightMargin: 10 }
        clip: true; spacing: 4; model: v.found
        highlightMoveDuration: 160; highlightResizeDuration: 160
        highlight: Rectangle { radius: 14; color: v.cfg.accent; opacity: 0.25 }
        delegate: Item {
            id: row
            required property var modelData
            required property int index
            width: list.width; height: modelData.image ? 92 : 46
            Icon { visible: !row.modelData.image; x: 12; y: 14; width: 18; height: 18; name: "text"; opacity: 0.6 }
            ClippingRectangle {
                visible: row.modelData.image; x: 8; y: 8; width: 132; height: 76; radius: 10; color: Theme.fade(0.08)
                Image { id: pic; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 264; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } }
            }
            Process {
                running: row.modelData.image && v.active
                command: ["sh", "-c", '[ -s "$2" ] || cliphist decode "$1" > "$2"', "sh", row.modelData.id, v.dir + "/" + row.modelData.id]
                onExited: code => { if (code === 0) pic.source = "file://" + v.dir + "/" + row.modelData.id }
            }
            T { x: row.modelData.image ? 154 : 42; width: row.width - x - 44; y: row.modelData.image ? 26 : 14; text: row.modelData.text; maximumLineCount: 1; font.pixelSize: 14 }
            T { visible: row.modelData.image; x: 154; y: 48; text: row.modelData.sub; font.pixelSize: 12; opacity: 0.55 }
            MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onPositionChanged: list.currentIndex = row.index; onClicked: v.copy(row.modelData) }
            Item {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 30; height: 30; visible: list.currentIndex === row.index
                Icon { anchors.centerIn: parent; width: 16; height: 16; name: "trash"; opacity: xm.containsMouse ? 1 : 0.5 }
                MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); v.drop(row.modelData) } }
            }
        }
    }
    T { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; font.pixelSize: 11; opacity: 0.45; text: L.t("Enter: скопіювати   Del: видалити   Tab: фільтр") }
}
