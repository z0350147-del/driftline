import QtQuick
import qs.qml.core

// жива хвиля: у тиші гойдається, під музику здіймається. Малює відеокарта
ShaderEffect {
    id: w
    property var levels: []
    property color tint
    property bool live: true
    property bool soft: false
    property real edge: soft ? 1 : 0
    property real time: 0
    property size size: Qt.size(width, height)
    property var now: Array(16).fill(0)
    property matrix4x4 lv: Qt.matrix4x4(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)   // без цього нерухома картинка малює шпичаки
    readonly property bool idle: levels.length === 0
    fragmentShader: "../../shaders/swell.frag.qsb"
    function step(dt) {
        time += dt
        const n = levels.length, a = []; let sum = 0
        for (let i = 0; i < 16; i++) { const to = n ? Math.min(1, (levels[Math.floor(i * n / 16)] ?? 0) / 100) : 0; a.push(now[i] + (to - now[i]) * Math.min(1, dt * 9)); sum += a[i] }
        now = a; lv = Qt.matrix4x4(...a); still = !n && sum < 0.02
    }
    property bool still: true
    // у тиші вистачає 25 кадрів на секунду
    Timer { interval: 40; repeat: true; running: w.live && w.visible && w.still && w.idle && !Load.heavy; onTriggered: w.step(0.04) }
    FrameAnimation { running: w.live && w.visible && !(w.still && w.idle); onTriggered: w.step(Math.min(0.05, frameTime)) }
}
