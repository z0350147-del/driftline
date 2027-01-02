import QtQuick
Rectangle {
    id: chip
    property var cfg
    property string text
    property bool on: false
    signal clicked()
    height: 34; radius: 17
    color: cfg.cardColor
    scale: m.pressed ? 0.92 : m.containsMouse ? 1.04 : 1
    Behavior on scale { NumberAnimation { duration: 150 * Load.k } }
    Rectangle {
        anchors.fill: parent; radius: parent.radius
        opacity: chip.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 250 * Load.k } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: chip.cfg.color1 }
            GradientStop { position: 1; color: chip.cfg.color2 }
        }
    }
    T { color: chip.on ? Theme.bg : Theme.text; anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; text: chip.text }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); chip.clicked() } }
}
