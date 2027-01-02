import QtQuick

// заставка: лого зринає з води, далі темрява стікає вниз і відкриває вхід
Item {
    id: o
    property color accent
    property color accent2
    property string face
    property real k: 1
    property real open: 0
    property bool leaving: false
    signal reveal()
    signal done()
    // людина вже друкує: не тримаємо її
    function skip() { if (!leaving) { intro.stop(); leave() } }
    function leave() { leaving = true; reveal(); out.start() }

    ShaderEffect {
        anchors.fill: parent
        property real open: o.open
        property real beam: 0
        property real mode: 0
        property real t: 0
        property size res: Qt.size(width, height)
        property color accent: o.accent
        fragmentShader: "veil.frag.qsb"
        NumberAnimation on t { from: 0; to: 12; duration: 12000 }
    }
    Item {
        id: box
        property real fall: 0
        width: 420; height: 330; scale: o.k; anchors.centerIn: parent; anchors.verticalCenterOffset: fall * o.k
        Repeater {
            model: 3
            Rectangle {
                id: ripple
                required property int index
                property real q: 0
                x: 210 - width / 2; y: 110 - width / 2; width: 200 + 460 * q; height: width; radius: width / 2; color: "transparent"; border { width: 2; color: o.accent }
                opacity: q > 0 ? (1 - q) * 0.45 : 0
                SequentialAnimation on q { PauseAnimation { duration: 320 + ripple.index * 240 } NumberAnimation { to: 1; duration: 1400; easing.type: Easing.OutCubic } }
            }
        }
        ShaderEffect {
            id: sea
            property real t: 0.12
            property real level: 0
            property real px: 1 / (width * o.k)
            property color c1: o.accent
            // той самий другий колір, що й у справжнього лого; сірий акцент відтінку не має
            property color c2: c1.hslSaturation < 0.08 ? Qt.darker(o.accent2, 1.9) : Qt.hsla((c1.hslHue + 0.86) % 1, Math.max(0.55, c1.hslSaturation * 0.9), Math.max(0.35, c1.hslLightness * 0.72), 1)
            x: 210 - width / 2; y: 110 - height / 2; width: 220 * size; height: width; fragmentShader: "sea.frag.qsb"
            property real size: 0.7
            NumberAnimation on size { to: 1; duration: 850; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
            NumberAnimation on level { to: 1; duration: 1300; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
            NumberAnimation on t { from: 0.12; to: 1.12; duration: 7000; loops: Animation.Infinite }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 254; spacing: 3
            Repeater { model: "driftline".split("")
                Text { id: ch; required property int index; required property string modelData; property real q: 0; text: modelData; color: "#ffffff"; opacity: Math.min(1, q); font { family: o.face; pixelSize: 36; weight: 600 } transform: Translate { y: (1 - ch.q) * 34 }
                    SequentialAnimation on q { PauseAnimation { duration: 200 + ch.index * 45 } NumberAnimation { to: 1; duration: 560; easing.type: Easing.OutBack; easing.overshoot: 1.6 } } } }
        }
    }
    NumberAnimation on opacity { from: 0; to: 1; duration: 260 }
    SequentialAnimation { id: intro; running: true; PauseAnimation { duration: 1500 } ScriptAction { script: o.leave() } }
    SequentialAnimation {
        id: out
        ParallelAnimation {
            NumberAnimation { target: o; property: "open"; to: 1; duration: 1100; easing.type: Easing.InOutCubic }
            NumberAnimation { target: box; property: "opacity"; to: 0; duration: 440; easing.type: Easing.InCubic }
            NumberAnimation { target: box; property: "fall"; to: 150; duration: 560; easing.type: Easing.InCubic }
        }
        ScriptAction { script: o.done() }
    }
}
