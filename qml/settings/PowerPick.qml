import QtQuick
import qs.qml.core

// скільки рухів: три картки, і кожна рухається так, як рухатиметься панель
Item {
    id: p
    property var cfg
    signal picked(string key)
    width: 776; height: 250
    readonly property var kinds: [
        ["low", L.t("Мінімум"), L.t("Рухів мало, вони короткі й без відскоку. Для слабких комп’ютерів і батареї")],
        ["mid", L.t("Звично"), L.t("Плавно, але дрібниці не вантажать відеокарту")],
        ["high", L.t("Максимум"), L.t("Усі анімації на повну, кожен кадр. Відеокарта працює більше")]]
    Row {
        y: 62; spacing: 10
        Repeater {
            model: p.kinds
            Rectangle {
                id: c
                required property var modelData
                required property int index
                readonly property bool on: p.cfg.power === modelData[0]
                readonly property bool live: visible && (on || m.containsMouse)
                property real t: 0          // секунди сцени
                property real hop: 0        // де острівець: 0 вузький, 1 широкий
                width: 252; height: 172; radius: 20
                color: on ? Qt.tint(Theme.fade(0.06), Qt.alpha(p.cfg.color1, 0.16)) : m.containsMouse ? Theme.fade(0.12) : Theme.fade(0.06)
                border { width: 2; color: on ? p.cfg.color1 : "transparent" }
                scale: m.pressed ? 0.97 : 1
                Behavior on color { ColorAnimation { duration: 180 } }
                Behavior on border.color { ColorAnimation { duration: 220 } }
                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                // на мінімумі сцена стоїть, на звичному йде спільним тактом, на максимумі кожен кадр
                Timer { interval: 40; repeat: true; running: c.live && c.index === 1; onTriggered: c.t += 0.04 }
                FrameAnimation { running: c.live && c.index === 2; onTriggered: c.t += frameTime }
                Timer { interval: 1500; repeat: true; triggeredOnStart: true; running: c.live; onTriggered: c.hop = c.hop ? 0 : 1; onRunningChanged: if (!running) c.hop = 0 }
                Behavior on hop { NumberAnimation { duration: [160, 420, 620][c.index]; easing { type: c.index ? Easing.OutBack : Easing.OutCubic; overshoot: [0, 1.1, 2.4][c.index] } } }
                Rectangle {
                    x: 12; y: 12; width: parent.width - 24; height: 74; radius: 13; color: Theme.fade(0.07); clip: true
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 9; width: 58 + c.hop * 54; height: 18; radius: 9; color: c.on ? p.cfg.color1 : Theme.fade(0.5)
                        Behavior on color { ColorAnimation { duration: 220 } }
                    }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 } spacing: 4; height: 30
                        Repeater {
                            model: 17
                            Rectangle {
                                required property int index
                                readonly property real a: Math.abs(Math.sin(index * 0.72 + c.t * 2.6) * Math.cos(index * 0.31 - c.t * 1.3))
                                anchors.bottom: parent.bottom; width: 5; radius: 2.5; height: 5 + (c.index ? 24 : 10) * a; color: Theme.text; opacity: c.on ? 0.75 : 0.35
                            }
                        }
                    }
                }
                T { x: 14; y: 95; text: c.modelData[1]; font { pixelSize: 15; bold: true } }
                T { x: 14; y: 116; width: parent.width - 28; text: c.modelData[2]; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; font.pixelSize: 11; opacity: 0.65 }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); p.picked(c.modelData[0]) } }
            }
        }
    }
}
