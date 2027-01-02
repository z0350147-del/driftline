import QtQuick

// кнопка налаштувань: підпис, за потреби іконка
Rectangle {
    id: b
    property var cfg
    property string label
    property string icon
    property bool on: false
    signal clicked()
    readonly property color ink: on ? Theme.bg : Theme.text
    implicitWidth: line.width + (label ? 28 : 16); implicitHeight: 34; radius: height / 2
    color: on ? cfg.color1 : m.containsMouse ? Theme.fade(0.16) : Theme.fade(0.08)
    scale: m.pressed ? 0.92 : on && m.containsMouse ? 1.04 : 1
    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
    Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
    Row {
        id: line
        anchors.centerIn: parent; spacing: 7
        Icon { visible: b.icon !== ""; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: b.icon; tint: b.ink }
        T { visible: b.label !== ""; anchors.verticalCenter: parent.verticalCenter; text: b.label; color: b.ink }
    }
    Pulse { id: pulse; tint: b.cfg.color1 }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); pulse.hit(); b.clicked() } }
}
