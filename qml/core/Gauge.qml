import QtQuick
import qs.qml.core

Item {
    id: g
    property real value: 0
    property bool live: true
    property color tint
    property string text
    property string label
    Behavior on value { enabled: g.live && g.visible && !Screens.hidden; NumberAnimation { duration: 300 * Load.k } }   // лінійно й довше за замір: кільце не спиняється між ними
    ShaderEffect {
        anchors.fill: parent; fragmentShader: "../../shaders/gauge.frag.qsb"
        property real value: Math.max(0.01, Math.min(1, g.value))
        property size res: Qt.size(width, height)
        property color tint: g.tint
        property color track: Theme.fade(0.1)
    }
    T { anchors.centerIn: parent; text: g.text; font { pixelSize: 28; bold: true } }
    T { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 56; text: g.label; opacity: 0.65; font.pixelSize: 12 }
}
