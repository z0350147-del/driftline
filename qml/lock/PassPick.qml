import QtQuick
import Quickshell.Widgets
import qs.qml.core

// вибір вигляду пароля: на кожній плитці він сам себе набирає
Grid {
    id: g
    property var cfg
    signal picked(string look)
    readonly property color tone: cfg.color1
    columns: 3; spacing: 10
    // спільний сценарій: набрав, перевірка, раз пустило, раз ні
    property int at: 0
    readonly property bool fail: Math.floor(at / 26) % 2 === 1
    readonly property int beat: at % 26
    Timer { interval: 190; repeat: true; running: g.visible; onTriggered: g.at = (g.at + 1) % 52 }
    Repeater {
        model: [["shapes", L.t("Фігурки")], ["dots", L.t("Крапки")], ["wave", L.t("Хвиля")], ["line", L.t("Лінія")], ["code", L.t("Шифр")], ["hide", L.t("Без сліду")]]
        Item {
            id: t
            required property var modelData
            required property int index
            readonly property bool sel: g.cfg.lockPass === modelData[0]
            width: 252; height: 104
            scale: m.pressed ? 0.96 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
            ClippingRectangle {
                width: 252; height: 76; radius: 20; color: "#141019"
                Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 480; source: Thumbs.url(g.cfg.lockWall || g.cfg.wallpaper); opacity: 0.55 }
                Rectangle {
                    anchors.centerIn: parent; width: 224; height: 50; radius: 25; color: "#b30d0b14"; border { width: 1; color: g.fail && g.beat > 15 && g.beat < 22 ? "#ff5a6a" : "#40ffffff" }
                    LockInput {
                        anchors.centerIn: parent; width: 320; height: 72; scale: 0.66
                        look: t.modelData[0]; a: g.tone; b: LockKit.second(g.tone)
                        length: g.beat < 2 || g.beat > 15 ? 0 : Math.min(7, g.beat - 1)
                        busy: g.beat > 10 && g.beat <= 15; good: !g.fail && g.beat > 15 && g.beat < 22; bad: g.fail && g.beat > 15 && g.beat < 22
                    }
                }
                Rectangle { anchors.fill: parent; radius: 20; color: "transparent"; border { width: t.sel ? 3 : m.containsMouse ? 2 : 0; color: t.sel ? g.cfg.color1 : "#80ffffff" } }
            }
            T { y: 81; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: t.modelData[1]; font { pixelSize: 13; bold: t.sel } }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); g.picked(t.modelData[0]) } }
        }
    }
}
