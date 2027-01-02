import QtQuick
import qs.qml.core

// стрілка біля рядка: за нею його підпункти
Rectangle {
    id: b
    property bool open: false
    property color accent
    signal clicked()
    width: 34; height: 28; radius: 14; color: open ? Qt.alpha(accent, 0.22) : Theme.fade(m.containsMouse ? 0.16 : 0.08)
    scale: m.pressed ? 0.9 : 1
    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
    Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
    Icon {
        anchors.centerIn: parent; width: 18; height: 18; name: "chev"; tint: b.open ? b.accent : Theme.text
        rotation: b.open ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
    }
    MouseArea { id: m; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); b.clicked() } }
}
