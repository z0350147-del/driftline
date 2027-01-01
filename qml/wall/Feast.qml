import QtQuick
import qs.qml.core

// святковий стіл 1 січня: ніч, сяйво, сніг і гірлянда поверх шпалери людини
ShaderEffect {
    id: f
    property color accent
    property real night: 1          // наскільки затемнити шпалеру під собою
    property real t: 0
    property size res: Qt.size(width, height)
    fragmentShader: "../../shaders/fest.frag.qsb"
    // стіл не видно, гра чи рендер: завмирає
    NumberAnimation on t { from: 0; to: 3600; duration: 3600000; loops: Animation.Infinite; running: true; paused: running && (Screens.hidden || Screens.covered || Screens.locked || Load.heavy) }
}
