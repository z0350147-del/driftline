import QtQuick
import qs.qml.core

// цифра року: золота, під снігом; нуль плететься вінком
Item {
    id: d
    property string text
    property real size: 300
    property real t: 0              // секунди від півночі
    readonly property bool ring: text === "0"
    width: ring ? size * 1.04 : face.implicitWidth; height: size * 1.26
    Item {
        id: plate
        anchors { fill: parent; leftMargin: -d.size * 0.08; rightMargin: -d.size * 0.08 }
        visible: !d.ring
        layer.enabled: visible; layer.mipmap: true; layer.smooth: true
        layer.effect: ShaderEffect {
            property real t: d.t
            property real em: d.size
            property size res: Qt.size(width, height)
            fragmentShader: "../../shaders/gold.frag.qsb"
        }
        Text { id: face; anchors.centerIn: parent; text: d.ring ? "" : d.text; color: "#ffffff"; font { family: Theme.display; weight: Font.Black; pixelSize: d.size } }
    }
    ShaderEffect {
        visible: d.ring
        anchors.centerIn: parent
        width: d.size * 1.16; height: width
        property real t: d.t
        fragmentShader: "../../shaders/wreath.frag.qsb"
    }
}
