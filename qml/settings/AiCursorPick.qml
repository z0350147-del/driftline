import QtQuick
import qs.qml.core

// «Курсор ШІ»: форма, колір, розмір і підпис
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    height: 300

    component Head: T { font { pixelSize: 14; bold: true } }
    component Chip: Rectangle {
        id: chip
        property string label
        property bool sel
        signal picked()
        width: word.implicitWidth + 30; height: 34; radius: 17
        color: sel ? Qt.alpha(p.cfg.color1, 0.3) : cm.containsMouse ? Theme.fade(0.13) : Theme.fade(0.07); border { width: sel ? 2 : 0; color: p.cfg.color1 }
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        scale: cm.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
        T { id: word; anchors.centerIn: parent; text: chip.label; font.pixelSize: 13 }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); chip.picked() } }
    }

    Head { text: L.t("Форма") }
    Row {
        y: 26; spacing: 8
        Repeater {
            model: [["arrow", L.t("Стрілка")], ["dart", L.t("Гостра")], ["soft", L.t("М’яка")], ["drop", L.t("Крапля")]]
            Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool sel: (p.cfg.aiCursorShape ?? "arrow") === modelData[0]
                width: 196; height: 96; radius: 20; color: Theme.fade(m.containsMouse ? 0.12 : 0.055); border { width: sel ? 2 : 0; color: p.cfg.color1 }
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                scale: m.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                transform: Appear { key: p.visible; delay: 20 + card.index * 40; from: 14 }
                AiArrow { x: 86; y: m.containsMouse ? 16 : 22; Behavior on y { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } } cfg: p.cfg; shape: card.modelData[0]; named: false; size: 1.15 }
                T { y: 72; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: card.modelData[1]; font { pixelSize: 12; bold: card.sel } }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.changed("aiCursorShape", card.modelData[0]) } }
            }
        }
    }

    Head { y: 140; text: L.t("Колір") }
    Row {
        y: 166; spacing: 10
        Chip { label: L.t("Як у того, хто відповідає"); sel: (p.cfg.aiCursorColor ?? "auto") === "auto"; onPicked: p.changed("aiCursorColor", "auto") }
        Repeater {
            model: ["#d97757", "#4285f4", "#10a37f", "#a855f7", "#ec4899", "#ef4444", "#facc15", "#ffffff"]
            Rectangle {
                id: dot
                required property string modelData
                readonly property bool sel: p.cfg.aiCursorColor === modelData
                width: 34; height: 34; radius: 17; color: modelData; border { width: sel ? 3 : 0; color: Theme.text }
                scale: sel ? 1.12 : dm.containsMouse ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } }
                MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.changed("aiCursorColor", dot.modelData) } }
            }
        }
    }

    Head { y: 222; text: L.t("Розмір і підпис") }
    Row {
        y: 248; spacing: 8
        Repeater {
            model: [[0.8, L.t("Малий")], [1, L.t("Звичайний")], [1.4, L.t("Великий")]]
            Chip { required property var modelData; label: modelData[1]; sel: Math.abs((p.cfg.aiCursorSize ?? 1) - modelData[0]) < 0.05; onPicked: p.changed("aiCursorSize", modelData[0]) }
        }
        Item { width: 18; height: 1 }
        Chip { label: L.t("Показувати ім’я"); sel: p.cfg.aiCursorName ?? true; onPicked: p.changed("aiCursorName", !(p.cfg.aiCursorName ?? true)) }
    }
}
