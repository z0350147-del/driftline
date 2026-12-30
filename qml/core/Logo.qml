import Quickshell.Widgets
import QtQuick

// лого driftline: хвилі течуть у колі, а на їхній лінії гойдається куля.
// Усе малюється в справжньому розмірі; хвилі лише зсуваються, тому це легко для відеокарти
Item {
    id: mark
    property color c1: "#a78bfa"
    // другий колір береться поруч на колірному колі
    property color c2: Qt.hsla((c1.hslHue + 0.86) % 1, Math.max(0.55, c1.hslSaturation * 0.9), Math.max(0.35, c1.hslLightness * 0.72), 1)
    property bool running: visible
    property real t: 0.12
    property real level: 1      // 0 порожньо, 1 хвилі на місці
    readonly property real tau: 2 * Math.PI
    width: 200; height: 200
    NumberAnimation on t { from: 0.12; to: 1.12; duration: 7000; loops: Animation.Infinite; running: mark.running; paused: running && Load.heavy }
    function rise() { filling.restart() }
    NumberAnimation { id: filling; target: mark; property: "level"; from: 0; to: 1; duration: 1500; easing.type: Easing.OutBack; easing.overshoot: 1.1 }

    // висота передньої хвилі в точці x (0..1)
    function crest(x) { return width * (0.6 + 0.062 * Math.sin(tau * (x + t))) + (1 - level) * width * 0.5 }

    ClippingRectangle {
        anchors.fill: parent; radius: width / 2
        color: Qt.tint("#0b0a12", Qt.alpha(mark.c2, 0.22))

        LogoWave { logo: mark; base: 0.47; amp: 0.05; shift: 0.35 - mark.t; upper: Qt.alpha(mark.c2, 0.55); lower: Qt.alpha(mark.c2, 0.2) }

        // куля пливе лінією: піднімається з хвилею і трохи хилиться вбік
        Item {
            id: orb
            readonly property real px: 0.5 + 0.1 * Math.sin(mark.tau * mark.t)
            readonly property real r: mark.width * 0.125
            x: mark.width * px; y: mark.crest(px) - r * 1.25
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    readonly property real k: orb.r * (2.1 - index * 0.32)
                    x: -k; y: -k; width: 2 * k; height: 2 * k; radius: k
                    color: Qt.alpha(mark.c1, 0.1)
                }
            }
            Rectangle {
                x: -orb.r; y: -orb.r; width: 2 * orb.r; height: 2 * orb.r; radius: orb.r
                gradient: Gradient {
                    GradientStop { position: 0; color: "#ffffff" }
                    GradientStop { position: 1; color: Qt.tint(mark.c1, "#66ffffff") }
                }
            }
        }

        LogoWave { logo: mark; base: 0.6; amp: 0.062; shift: mark.t; upper: mark.c1; lower: mark.c2 }
        LogoWave { logo: mark; base: 0.74; amp: 0.045; shift: 0.6 - 2 * mark.t; upper: Qt.alpha(mark.c2, 0.75); lower: Qt.alpha(mark.c2, 0.95) }
    }
    Rectangle {
        anchors.fill: parent; radius: width / 2; color: "transparent"
        border { width: Math.max(1, mark.width / 90); color: Qt.alpha(mark.c1, 0.35) }
    }
}
