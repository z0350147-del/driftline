import QtQuick
import qs.qml.core

// кнопка вікна знімків
Rectangle {
    id: k
    property var cfg
    property string icon
    property string label
    property string tip
    property bool on: false
    property bool ring: false
    property bool red: false
    property bool big: false
    signal clicked()
    readonly property color ink: on ? red ? "#ffffff" : Theme.bg : ring ? cfg.color1 : "#ffffff"
    width: Math.max(height, line.width + (label && label !== "✕" ? 26 : 0)); height: big ? 44 : 36; radius: height / 2
    color: on ? red ? "#ff453a" : cfg.color1 : m.containsMouse ? "#3a3a3c" : "#1c1c1e"
    border { width: ring ? 2 : 0; color: cfg.color1 }
    Behavior on color { ColorAnimation { duration: 160 * Load.k } }
    Behavior on width { NumberAnimation { duration: 240 * Load.k; easing.type: Easing.OutCubic } }
    scale: m.pressed ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
    Row {
        id: line
        anchors.centerIn: parent; spacing: 7
        Icon { visible: k.icon !== ""; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: k.icon; tint: k.ink }
        Text { visible: k.label !== ""; anchors.verticalCenter: parent.verticalCenter; text: k.label; color: k.ink; font { pixelSize: 13; bold: true } }
        Text { visible: !k.big && k.tip !== ""; anchors.verticalCenter: parent.verticalCenter; text: k.tip; color: k.ink; opacity: 0.55; font.pixelSize: 11 }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: k.clicked() }
}
