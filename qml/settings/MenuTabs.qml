import QtQuick
import qs.qml.core

// вкладки меню: перетягнути, щоб поміняти місцями, або сховати
Item {
    id: p
    property var cfg
    property var order: MenuKit.order(cfg)
    property int held: -1            // яку вкладку зараз тягнуть
    signal changed(string key, var value)
    readonly property int step: 40
    readonly property int tall: 62 + order.length * step + 14
    readonly property bool touched: order.join() !== MenuKit.stock.join() || MenuKit.stock.some(id => id !== 0 && !MenuKit.shown(cfg, id))
    width: 776; height: tall

    function flip(id) {
        if (id === 0) return
        const on = MenuKit.shown(cfg, id); Sfx.play(on ? "off" : "on")
        if (id === 9) { changed("aiPlace", ({ both: "side", side: "both", island: "off" })[cfg.aiPlace] ?? "island"); return }
        const a = Array.from(cfg.menuHide)
        changed("menuHide", on ? a.concat(id) : a.filter(x => x !== id))
    }
    function put(id, to) {
        const a = order.filter(x => x !== id); a.splice(Math.max(0, Math.min(a.length, to)), 0, id)
        if (a.join() !== order.join()) order = a
    }
    function drop() { held = -1; if (order.join() !== MenuKit.order(cfg).join()) { Sfx.pick(); changed("menuOrder", order) } }
    Connections { target: p.cfg; function onMenuOrderChanged() { if (p.held < 0) p.order = MenuKit.order(p.cfg) } }

    Btn {
        anchors.right: parent.right; y: 14; cfg: p.cfg; icon: "restart"; label: L.t("Як було спочатку"); visible: p.touched
        onClicked: { p.changed("menuOrder", MenuKit.stock.slice()); p.changed("menuHide", []); if (!MenuKit.shown(p.cfg, 9)) p.flip(9) }
    }
    Repeater {
        model: MenuKit.stock
        Rectangle {
            id: row
            required property int modelData
            readonly property bool mine: p.held === modelData
            readonly property bool on: MenuKit.shown(p.cfg, modelData)
            readonly property real home: 62 + p.order.indexOf(modelData) * p.step
            property real hand: 0
            y: mine ? hand : home; z: mine || slide.running ? 2 : 0
            width: 776; height: 37; radius: 12
            color: mine ? Qt.tint(Theme.bg, Theme.fade(0.2)) : Theme.fade(area.containsMouse ? 0.12 : 0.05)
            scale: mine ? 1.015 : 1
            Behavior on y { enabled: !row.mine; NumberAnimation { id: slide; duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 160 * Load.k } }
            Behavior on color { ColorAnimation { duration: 160 * Load.k } }
            Grid { x: 16; anchors.verticalCenter: parent.verticalCenter; columns: 2; spacing: 4; opacity: 0.45; Repeater { model: 6; Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.text } } }
            Icon { x: 42; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: MenuKit.icons[row.modelData]; tint: row.on ? p.cfg.color1 : Theme.text; opacity: row.on ? 1 : 0.4 }
            T { x: 76; anchors.verticalCenter: parent.verticalCenter; text: MenuKit.name(row.modelData); font.pixelSize: 14; opacity: row.on ? 1 : 0.5 }
            MouseArea {
                id: area
                property real grab: 0
                anchors.fill: parent; hoverEnabled: true; preventStealing: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: m => { grab = m.y; row.hand = row.y; p.held = row.modelData }
                onPositionChanged: m => {
                    if (!row.mine) return
                    row.hand = Math.max(56, Math.min(62 + (p.order.length - 1) * p.step + 6, mapToItem(p, 0, m.y).y - grab))
                    p.put(row.modelData, Math.round((row.hand - 62) / p.step))
                }
                onReleased: p.drop()
                onCanceled: p.drop()
            }
            T { visible: row.modelData === 0; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: row.on ? L.t("Є, поки ввімкнено хоч один її блок") : L.t("Усі її блоки вимкнено"); font.pixelSize: 12; opacity: 0.5 }
            Rectangle {
                visible: row.modelData !== 0; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                width: 46; height: 26; radius: 13; color: row.on ? p.cfg.color1 : Theme.fade(0.16)
                Behavior on color { ColorAnimation { duration: 220 * Load.k } }
                Rectangle { y: 3; x: row.on ? 23 : 3; width: 20; height: 20; radius: 10; color: row.on ? Theme.bg : Theme.text; Behavior on x { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } } }
                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: p.flip(row.modelData) }
            }
        }
    }
}
