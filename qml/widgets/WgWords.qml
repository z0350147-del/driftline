import QtQuick
import qs.qml.core

// число й назва посеред води
Item {
    id: w
    property color ink
    property string text
    property string name
    T { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; text: w.text; color: w.ink; font { pixelSize: 36; bold: true } }
    T { anchors.centerIn: parent; anchors.verticalCenterOffset: 22; text: w.name; color: w.ink; opacity: 0.75; font.pixelSize: 12 }
}
