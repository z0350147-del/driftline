import QtQuick

// хвиля води; малює відеокарта
ShaderEffect {
    id: w
    property real level: 0
    property real phase: 0
    property real len: 18
    property color tint
    property bool running: visible && level > 0
    property size res: Qt.size(width, height)
    fragmentShader: "../../shaders/tide.frag.qsb"
    NumberAnimation on phase { from: 0; to: 2 * Math.PI; duration: 1400; loops: Animation.Infinite; running: w.running; paused: running && Load.heavy }
}
