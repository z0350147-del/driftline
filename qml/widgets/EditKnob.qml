import QtQuick
import qs.qml.core

// кругла кнопка редактора
Rectangle {
    id: kn
    property var cfg
    property string icon
    property string label
    property string tip
    property bool on: false
    property bool low: false        // підказка знизу: кнопка стоїть біля верхнього краю
    property bool danger: false
    property color dot: "transparent"
    signal clicked()
    width: label ? kl.implicitWidth + 24 : 36; height: 36; radius: 18
    color: on ? cfg.color1 : km.containsMouse ? danger ? "#d9485f" : "#3a3a3c" : "#1c1c1e"
    Behavior on color { ColorAnimation { duration: 160 * Load.k } }
    scale: km.pressed ? 0.88 : 1
    Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
    Text { id: kl; anchors.centerIn: parent; text: kn.label; color: kn.on ? Theme.bg : "#ffffff"; textFormat: Text.PlainText; font { pixelSize: 13; bold: true } }
    Icon { anchors.centerIn: parent; width: 18; height: 18; visible: !kn.label && kn.icon !== ""; name: kn.icon; tint: kn.on ? Theme.bg : "#ffffff" }
    Rectangle { anchors.centerIn: parent; visible: kn.dot.a > 0; width: 18; height: 18; radius: 9; color: kn.dot; border { width: 1; color: "#66ffffff" } }
    MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); kn.clicked() } }
    Rectangle {
        visible: km.containsMouse && kn.tip !== ""; z: 9; anchors.horizontalCenter: parent.horizontalCenter; y: kn.low ? kn.height + 14 : -32; width: kt.implicitWidth + 18; height: 26; radius: 13; color: "#000000"; border { width: 1; color: "#33ffffff" }
        Text { id: kt; anchors.centerIn: parent; text: kn.tip; color: "#ffffff"; font.pixelSize: 11 }
    }
}
