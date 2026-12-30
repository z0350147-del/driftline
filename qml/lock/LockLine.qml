import QtQuick

// жива нитка (drift line): тече, здригається від клавіш, по ній біжить комета під час перевірки
Item {
    id: line
    property color c1
    property color c2
    property real flat: 0        // пів ширини рівної ділянки посередині
    property real amp: 1
    property bool busy: false
    property real t: 0
    property real energy: 0
    property var pulses: []
    readonly property real mid: height / 2
    function pluck(power) {
        energy = Math.min(1.8, energy + power)
        pulses = pulses.concat([t]).slice(-6)
    }
    function yAt(x, phase, speed) {
        const u = x / width, d = Math.abs(x - width / 2)
        const s = Math.max(0, Math.min(1, (d - flat) / 240)), side = s * s * (3 - 2 * s)
        const edge = Math.sin(Math.PI * Math.max(0, Math.min(1, u)))
        let y = (Math.sin(u * 9.4 + t * 1.2 * speed + phase) * 26 + Math.sin(u * 21 - t * 2 * speed + phase * 2) * 10) * edge * side * amp * (1 + energy)
        for (const born of pulses) {
            const age = t - born
            if (age < 1.1) {
                const q = (d - flat - age * 850) / 50
                y -= 22 * Math.exp(-q * q) * (1 - age / 1.1) * side
            }
        }
        return mid + y
    }
    function age(i) { return i < pulses.length ? t - pulses[i] : 9 }

    FrameAnimation {
        running: line.visible
        onTriggered: { line.t += frameTime; line.energy *= Math.exp(-frameTime * 2.4) }
    }

    // усі три стрічки малює відеокарта (line.frag), процесор тут майже не працює
    ShaderEffect {
        anchors.fill: parent
        property size res: Qt.size(width, height)
        property real flatW: line.flat
        property real amp: line.amp
        property real t: line.t
        property real energy: line.energy
        property color c1: line.c1
        property color c2: line.c2
        property vector4d ages: Qt.vector4d(line.age(0), line.age(1), line.age(2), line.age(3))
        property vector2d ages2: Qt.vector2d(line.age(4), line.age(5))
        fragmentShader: Qt.resolvedUrl("../../shaders/line.frag.qsb")
    }

    Repeater {
        model: 14
        Rectangle {
            required property int index
            readonly property real x0: ((line.t * 0.55 - index * 0.012) % 1 + 1) % 1 * line.width
            visible: line.busy
            width: 16 - index; height: width; radius: width / 2
            x: x0 - width / 2; y: line.yAt(x0, 0, 1) - height / 2
            color: "#ffffff"; opacity: 1 - index / 14
        }
    }
}
