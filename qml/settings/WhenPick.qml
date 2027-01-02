import QtQuick
import qs.qml.core

// коли вмикати ігровий режим: на кожній картці маленький екран показує, що саме має статись
Item {
    id: p
    property var cfg
    signal picked(string key)
    readonly property int tall: 62 + 2 * 92 + 10 + 16
    width: 776; height: tall
    readonly property var kinds: [
        ["game", L.t("Коли запускаю гру"), L.t("Панель сама помітить гру, навіть якщо вона у вікні")],
        ["full", L.t("Коли гра на весь екран"), L.t("Гра у маленькому вікні не рахується")],
        ["any", L.t("Коли будь-що на весь екран"), L.t("Гра, фільм чи відео в браузері")],
        ["hand", L.t("Тільки кнопкою"), L.t("Сам не ввімкнеться: нижче зʼявиться кнопка")]]
    Grid {
        y: 62; columns: 2; spacing: 10
        Repeater {
            model: p.kinds
            Rectangle {
                id: c
                required property var modelData
                required property int index
                readonly property bool on: p.cfg.gameWhen === modelData[0]
                readonly property bool live: visible && (on || m.containsMouse)
                property real hop: 0        // 0 ще спокійно, 1 режим увімкнувся
                width: 383; height: 92; radius: 18
                color: on ? Qt.tint(Theme.fade(0.06), Qt.alpha(p.cfg.color1, 0.16)) : m.containsMouse ? Theme.fade(0.12) : Theme.fade(0.06)
                border { width: 2; color: on ? p.cfg.color1 : "transparent" }
                scale: m.pressed ? 0.98 : 1
                Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                Behavior on border.color { ColorAnimation { duration: 220 * Load.k } }
                Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
                onLiveChanged: if (!live) hop = 0
                Timer { interval: 1700; repeat: true; triggeredOnStart: true; running: c.live && !Load.low; onTriggered: c.hop = c.hop ? 0 : 1 }
                Behavior on hop { NumberAnimation { duration: 420 * Load.k; easing.type: Easing.OutCubic } }

                Rectangle {
                    id: scr
                    readonly property real big: c.index === 0 ? 0.35 * c.hop : c.index === 3 ? 0 : c.hop
                    readonly property color lit: c.on ? p.cfg.color1 : Theme.fade(0.7)
                    x: 14; anchors.verticalCenter: parent.verticalCenter; width: 104; height: 64; radius: 11; color: Theme.fade(0.08); border { width: 1; color: Theme.fade(0.14) }
                    // вікно гри чи фільму
                    Rectangle {
                        visible: c.index < 3; anchors.centerIn: parent; width: 54 + 46 * scr.big; height: 34 + 26 * scr.big; radius: 7; color: Theme.fade(0.16)
                        Icon { anchors.centerIn: parent; width: 22; height: 22; name: c.index === 2 ? "play" : "pad"; tint: scr.lit }
                    }
                    // кнопка
                    Rectangle {
                        visible: c.index === 3; anchors.centerIn: parent; width: 46; height: 26; radius: 13; color: Qt.tint(Theme.fade(0.18), Qt.alpha(scr.lit, c.hop))
                        Rectangle { x: 3 + 20 * c.hop; y: 3; width: 20; height: 20; radius: 10; color: c.hop > 0.5 ? Theme.bg : Theme.text }
                    }
                    // блискавка: режим працює
                    Rectangle {
                        anchors { right: parent.right; top: parent.top; margins: 5 } width: 16; height: 16; radius: 8; color: scr.lit; opacity: c.hop; scale: 0.4 + 0.6 * c.hop
                        Icon { anchors.centerIn: parent; width: 11; height: 11; name: "bolt"; tint: Theme.bg }
                    }
                }
                Column {
                    x: 132; anchors.verticalCenter: parent.verticalCenter; spacing: 4; width: parent.width - x - 14
                    T { width: parent.width; text: c.modelData[1]; wrapMode: Text.WordWrap; maximumLineCount: 2; font { pixelSize: 14; bold: true } }
                    T { width: parent.width; text: c.modelData[2]; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; font.pixelSize: 11; opacity: 0.65 }
                }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); p.picked(c.modelData[0]) } }
            }
        }
    }
}
