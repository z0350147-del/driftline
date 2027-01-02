import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// меню робочого столу: права кнопка миші по шпалері або по віджету
Scope {
    id: m
    property var cfg
    property bool open: false
    property var widget: null       // { id, type }, якщо клацнули по віджету
    property point at
    signal picked(string what, var value)
    property var place: null        // монітор, на якому клацнули
    function show(x, y, w, o) { place = o ?? null; at = Qt.point(x, y); widget = w; open = true }
    function run(what, value) { if (what !== "random" && what !== "wall") open = false; picked(what, value) }
    // клавіші могли змінити в налаштуваннях
    FileView { id: keyStore; path: Quickshell.shellPath("keys.json"); watchChanges: true; onFileChanged: reload(); printErrors: false }
    readonly property var keys: { try { return JSON.parse(keyStore.text()) ?? {} } catch (e) { return {} } }
    function keyOf(id, usual) { return (keys[id] ?? usual).split(" + ").map(k => k.charAt(0) + k.slice(1).toLowerCase()).join("+") }
    readonly property var rows: (widget ? [["pen", L.t("Змінити віджет") + " «" + WidgetKit.type(widget.type).name + "»", "edit", ""], ["trash", L.t("Прибрати віджет"), "remove", ""], []] : []).concat([
        ["image", L.t("Усі шпалери"), "walls", keyOf("wallpapers", "SUPER + W")], ["dice", L.t("Випадкова шпалера"), "random", ""], ["palette", L.t("Теми"), "themes", ""], [],
        ["grid", L.t("Редактор віджетів"), "widgets", keyOf("widgets", "SUPER + SHIFT + E")], ["star", L.t("Готові вигляди"), "looks", ""], ["lock", L.t("Редактор екрана блокування"), "lock", ""], [],
        ["tune", L.t("Налаштування"), "settings", ""]])

    PanelWindow {
        screen: m.place ?? Screens.home
        visible: m.open || box.opacity > 0
        // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
        onBackingWindowVisibleChanged: if (!backingWindowVisible && m.open) m.open = false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: m.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        // праве клацання повз меню переносить його туди
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: m.open = false }
        Rectangle {
            id: box
            readonly property bool flipX: m.at.x + width > parent.width - 10
            readonly property bool flipY: m.at.y + height > parent.height - 10
            x: Math.max(10, flipX ? m.at.x - width : m.at.x); y: Math.max(10, Math.min(parent.height - height - 10, flipY ? m.at.y - height : m.at.y))
            width: 324; height: col.height + 20; radius: 26; color: Theme.bg; border { width: 1; color: Theme.fade(0.14) }
            transformOrigin: flipY ? flipX ? Item.BottomRight : Item.BottomLeft : flipX ? Item.TopRight : Item.TopLeft
            opacity: m.open ? 1 : 0; scale: m.open ? 1 : 0.86
            Behavior on opacity { NumberAnimation { duration: 130 } }
            Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 1 } }
            focus: true
            Keys.onEscapePressed: m.open = false
            Keys.onDownPressed: hop(1)
            Keys.onUpPressed: hop(-1)
            Keys.onReturnPressed: { const r = m.rows[cur]; if (r?.length) m.run(r[2]) }
            property int cur: -1
            function hop(n) { let i = cur; do i = (i + n + m.rows.length) % m.rows.length; while (!m.rows[i].length); cur = i }
            Connections { target: m; function onOpenChanged() { box.cur = -1; if (m.open) box.forceActiveFocus() } }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            Column {
                id: col
                x: 10; y: 10; width: parent.width - 20
                // шпалери одразу тут: клац, і стоїть
                // край теж заокруглений: обрізана шпалера не стирчить рівним зрізом
                ClippingRectangle {
                    width: parent.width; height: pics.count ? 66 : 0; radius: 16; color: "transparent"
                    ListView {
                        id: strip
                        anchors.fill: parent; orientation: ListView.Horizontal; spacing: 8
                        property real want: 0
                        NumberAnimation { id: roll; target: strip; property: "contentX"; duration: 260; easing.type: Easing.OutCubic }
                        model: m.open || box.opacity > 0 ? pics : null
                        Pics { id: pics; dir: m.cfg.wallpaperDir || Thumbs.walls }
                        Connections { target: m; function onOpenChanged() { if (m.open) { Thumbs.warm(m.cfg.wallpaperDir || Thumbs.walls); strip.want = 0; strip.contentX = 0 } } }
                        delegate: ClippingRectangle {
                            id: pic
                            required property string filePath
                            width: 104; height: 66; radius: 16; color: "transparent"
                            Thumb { anchors.fill: parent; path: pic.filePath; scale: pa.containsMouse ? 1.08 : 1; Behavior on scale { NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } } }
                            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border { width: m.cfg.wallpaper === pic.filePath ? 3 : 0; color: m.cfg.color1 } }
                            MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); m.run("wall", pic.filePath) } }
                        }
                    }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: w => { strip.want = Math.max(0, Math.min(Math.max(0, strip.contentWidth - strip.width), strip.want - w.angleDelta.y * 1.4)); roll.to = strip.want; roll.restart() } }
                }
                Item { width: 1; height: pics.count ? 8 : 0 }
                Repeater {
                    model: m.rows
                    Item {
                        id: r
                        required property var modelData
                        required property int index
                        readonly property bool gap: modelData.length === 0
                        readonly property bool lit: rm.containsMouse || box.cur === index
                        width: col.width; height: gap ? 11 : 40
                        Rectangle { visible: r.gap; x: 14; y: 5; width: parent.width - 28; height: 1; color: Theme.fade(0.12) }
                        Rectangle { anchors.fill: parent; visible: !r.gap; radius: 16; color: r.lit ? r.modelData[2] === "remove" ? "#d9485f" : Theme.fade(0.12) : "transparent"; Behavior on color { ColorAnimation { duration: 120 } } }
                        Icon { visible: !r.gap; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: r.modelData[0] ?? ""; tint: r.lit && r.modelData[2] === "remove" ? "#ffffff" : m.cfg.color1 }
                        T { id: key; visible: !r.gap; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: r.modelData[3] ?? ""; font.pixelSize: 11; opacity: 0.45 }
                        T { visible: !r.gap; x: 44; width: parent.width - 58 - (key.text ? key.implicitWidth + 10 : 0); anchors.verticalCenter: parent.verticalCenter; text: r.modelData[1] ?? ""; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; font.pixelSize: 13; color: r.lit && r.modelData[2] === "remove" ? "#ffffff" : Theme.text }
                        MouseArea { id: rm; anchors.fill: parent; enabled: !r.gap; hoverEnabled: true; onClicked: { Sfx.pick(); m.run(r.modelData[2]) } }
                    }
                }
            }
        }
    }
}
