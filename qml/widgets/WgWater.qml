import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// вода за день: клік додає склянку, правий прибирає
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property int n: h.more.water
    readonly property int goal: 8
    Item {
        visible: v.look === "glass"; anchors.fill: parent
        ClippingRectangle {
            x: 40; y: 18; width: 90; height: 140; color: Theme.fade(0.07); radius: 16
            border { width: 2; color: Theme.fade(0.25) }
            Waves { anchors.fill: parent; level: Math.min(1, v.n / v.goal); tint: v.accent; running: v.live && visible && v.n > 0; Behavior on level { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } } }
        }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 168; text: v.n + " / " + v.goal; font { pixelSize: 20; bold: true } }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 194; text: v.n >= v.goal ? L.t("Норму випито") : L.t("Склянки води"); opacity: 0.6; font.pixelSize: 11 }
    }
    Item {
        visible: v.look === "drops"; anchors.fill: parent
        T { x: 22; y: 16; text: L.t("Склянки води"); font.bold: true } T { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; text: v.n + " / " + v.goal; color: v.accent; font { pixelSize: 17; bold: true } }
        Row { x: 22; y: 50; spacing: 8; Repeater { model: v.goal
            Rectangle { required property int index; readonly property bool on: index < v.n; width: 30; height: 38; radius: 10; color: on ? v.accent : Theme.fade(0.1); scale: on ? 1 : 0.88
                Behavior on color { ColorAnimation { duration: 260 } } Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutBack } } } } }
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { Sfx.pick(); v.h.more.drink(e.button === Qt.RightButton ? -1 : 1) } }
}
