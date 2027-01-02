import QtQuick
import Quickshell.Widgets
import qs.qml.core

// сторінка «Курсор»: картки на вибір і місце, де його видно в ділі
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    readonly property int tall: 456
    height: tall
    property bool ai: false      // твій курсор чи курсор ШІ
    onVisibleChanged: if (!visible) ai = false
    AiCursorPick { y: 152; width: 808; cfg: p.cfg; visible: opacity > 0; opacity: p.ai ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 * Load.k } } onChanged: (k, v) => p.changed(k, v) }
    Grid {
        visible: opacity > 0; opacity: p.ai ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
        y: 152; columns: 5; spacing: 8
        Repeater {
            model: Cursors.list
            Rectangle {
                id: k
                required property var modelData
                required property int index
                readonly property string key: modelData[0]
                readonly property bool sel: p.cfg.cursorLook === key
                readonly property bool own: key === "system"
                width: 155; height: 96; radius: 20; color: Theme.fade(m.containsMouse ? 0.12 : 0.055)
                border { width: sel ? 2 : 0; color: p.cfg.color1 }
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                scale: m.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                transform: Appear { key: p.visible; delay: 20 + k.index * 22; from: 14 }
                // половина світла, половина темна: видно, як курсор читається на обох
                Rectangle { x: 8; y: 8; width: 139; height: 58; radius: 14; color: "#0d0c12"
                    Rectangle { width: 69; height: 58; topLeftRadius: 14; bottomLeftRadius: 14; color: "#ece8f3" } }
                Repeater {
                    model: k.own ? [] : ["a", "h"]
                    Image { required property string modelData; required property int index; x: 8 + index * 70 + 14; y: 17; width: 40; height: 40; sourceSize: Qt.size(80, 80); asynchronous: true; mipmap: true; source: Cursors.pic(k.key, modelData)
                        rotation: m.containsMouse ? -8 : 0; Behavior on rotation { NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } } }
                }
                Icon { visible: k.own; x: 28; y: 24; width: 26; height: 26; name: "back"; tint: "#14131b" }
                Icon { visible: k.own; x: 100; y: 24; width: 26; height: 26; name: "cursor"; tint: "#f3f0fa" }
                T { x: 8; y: 72; width: 139; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; font { pixelSize: 12; bold: k.sel }
                    text: Cursors.busy === k.key ? L.t("Зачекай…") : Cursors.failed === k.key ? L.t("Немає інтернету") : k.modelData[1] }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.changed("cursorLook", k.key) } }
            }
        }
    }
    // шпалера, як на інших сторінках, а на ній плитки: наводиш і бачиш курсор у ділі
    ClippingRectangle {
        width: 808; height: 140; radius: 24; color: "#141019"
        Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; source: Thumbs.url(p.cfg.wallpaper); opacity: 0.85 }
        // курсор ШІ сам ходить по шпалері: так його й буде видно
        AiArrow {
            id: sample
            visible: p.ai; cfg: p.cfg; x: 90; y: 66
            SequentialAnimation { running: sample.visible && p.visible; loops: Animation.Infinite
                ParallelAnimation { NumberAnimation { target: sample; property: "x"; to: 420; duration: 700; easing.type: Easing.InOutCubic } NumberAnimation { target: sample; property: "y"; to: 30; duration: 700; easing.type: Easing.InOutCubic } }
                PauseAnimation { duration: 500 }
                ParallelAnimation { NumberAnimation { target: sample; property: "x"; to: 640; duration: 600; easing.type: Easing.InOutCubic } NumberAnimation { target: sample; property: "y"; to: 80; duration: 600; easing.type: Easing.InOutCubic } }
                PauseAnimation { duration: 500 }
                ParallelAnimation { NumberAnimation { target: sample; property: "x"; to: 90; duration: 800; easing.type: Easing.InOutCubic } NumberAnimation { target: sample; property: "y"; to: 66; duration: 800; easing.type: Easing.InOutCubic } }
                PauseAnimation { duration: 400 }
            }
        }
        Row {
            anchors { right: parent.right; top: parent.top; margins: 14 } spacing: 6
            Repeater {
                model: [[false, L.t("Твій курсор")], [true, L.t("Курсор ШІ")]]
                Rectangle {
                    id: seg
                    required property var modelData
                    readonly property bool sel: p.ai === modelData[0]
                    width: sw.implicitWidth + 28; height: 32; radius: 16; color: sel ? p.cfg.color1 : "#b3000000"; Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                    T { id: sw; anchors.centerIn: parent; text: seg.modelData[1]; color: seg.sel ? Theme.bg : "#ffffff"; font { pixelSize: 12; bold: true } }
                    MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); p.ai = seg.modelData[0] } }
                }
            }
        }
        Rectangle { visible: !p.ai; x: 14; y: 14; width: tip.implicitWidth + 28; height: 32; radius: 16; color: "#b3000000"
            T { id: tip; anchors.centerIn: parent; text: L.t("Наведи сюди й подивись на нього в ділі"); color: "#ffffff"; font.pixelSize: 12 } }
        Row {
            visible: !p.ai; x: 14; y: 74; spacing: 8
            Repeater {
                model: [[L.t("Кнопка"), Qt.PointingHandCursor], [L.t("Текст"), Qt.IBeamCursor], [L.t("Тягнути"), Qt.OpenHandCursor], [L.t("Чекати"), Qt.BusyCursor], [L.t("Рухати"), Qt.SizeAllCursor], [L.t("Розмір"), Qt.SizeHorCursor], [L.t("Не можна"), Qt.ForbiddenCursor]]
                Rectangle {
                    required property var modelData
                    width: (780 - 48) / 7; height: 52; radius: 18; color: t.containsMouse ? "#d9000000" : "#99000000"; Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                    border { width: t.containsMouse ? 2 : 0; color: p.cfg.color1 }
                    T { anchors.centerIn: parent; text: parent.modelData[0]; color: "#ffffff"; font.pixelSize: 13 }
                    MouseArea { id: t; anchors.fill: parent; hoverEnabled: true; cursorShape: parent.modelData[1] }
                }
            }
        }
    }
}
