import QtQuick
import qs.qml.core

Rectangle {
    id: k
    property string icon
    property bool on: false
    property color tint
    signal clicked()
    width: 42; height: 42; radius: height / 2
    color: on ? tint : Theme.fade(m.containsMouse ? 0.24 : 0.12)
    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
    scale: m.pressed ? 0.85 : m.containsMouse ? 1.08 : 1
    Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
    Icon { anchors.centerIn: parent; name: k.icon; tint: k.on ? Theme.bg : Theme.text }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: k.clicked() }
}
