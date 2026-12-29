import QtQuick

// сніг малює відеокарта одним шейдером, процесор майже не зайнятий
ShaderEffect {
    id: snow
    property bool running: true
    property real t: 0
    property size res: Qt.size(width, height)
    fragmentShader: "snow.frag.qsb"
    NumberAnimation on t { from: 0; to: 1; duration: 120000; loops: Animation.Infinite; running: snow.running }
}
