import QtQuick
import qs.qml.core

// заставка запуску: лого спливає, потім завіса відкриває стіл
Item {
    id: v
    property string kind: "tide"        // tide, beam, iris
    property color accent: "#a78bfa"
    property real open: 0
    property real beam: 0
    signal reveal()                     // панель може з'являтися
    signal done()
    readonly property bool iris: kind === "iris"

    ShaderEffect {
        anchors.fill: parent
        property real open: v.open
        property real beam: v.beam
        property real mode: ["tide", "beam", "iris"].indexOf(v.kind)
        property real t: 0
        property size res: Qt.size(width, height)
        property color accent: v.accent
        fragmentShader: "../../shaders/veil.frag.qsb"
        NumberAnimation on t { from: 0; to: 12; duration: 12000 }
    }
    Item {
        id: box
        width: 420; height: 330
        x: (v.width - width) / 2; y: (v.height - height) / 2
        opacity: 0; scale: 0.7
        Repeater {      // кола по воді, коли лого зринає
            model: 3
            Rectangle {
                id: wave
                required property int index
                property real k: 0
                anchors.centerIn: mark; width: 200 + 460 * k; height: width; radius: width / 2; color: "transparent"
                border { width: 2; color: v.accent }
                opacity: k > 0 ? (1 - k) * 0.45 : 0
                SequentialAnimation on k { PauseAnimation { duration: 420 + wave.index * 260 } NumberAnimation { to: 1; duration: 1500; easing.type: Easing.OutCubic } }
            }
        }
        Logo { id: mark; anchors.horizontalCenter: parent.horizontalCenter; width: 220; height: 220; c1: v.accent; Component.onCompleted: rise() }
        Wordmark { anchors.horizontalCenter: parent.horizontalCenter; y: 254 }
    }
    SequentialAnimation {
        running: true
        ParallelAnimation {
            NumberAnimation { target: box; property: "opacity"; to: 1; duration: 500 }
            NumberAnimation { target: box; property: "scale"; to: 1; duration: 900; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
        }
        PauseAnimation { duration: 750 }
        ScriptAction { script: if (v.kind === "beam") line.start() }
        PauseAnimation { duration: v.kind === "beam" ? 380 : 0 }
        ScriptAction { script: soon.start() }
        ParallelAnimation {
            NumberAnimation { target: v; property: "open"; to: 1; duration: 1250; easing.type: Easing.InOutCubic }
            NumberAnimation { target: box; property: "opacity"; to: 0; duration: v.iris ? 620 : 480; easing.type: Easing.InCubic }
            NumberAnimation { target: box; property: "scale"; to: v.iris ? 0.12 : v.kind === "beam" ? 1.25 : 0.94; duration: 620; easing.type: Easing.InCubic }
            // коло: лого влітає в острів; відплив: тоне разом із водою
            NumberAnimation { target: box; property: "y"; to: v.iris ? 28 - box.height / 2 : v.kind === "tide" ? (v.height - box.height) / 2 + 150 : (v.height - box.height) / 2; duration: 620; easing.type: Easing.InCubic }
        }
        ScriptAction { script: v.done() }
    }
    NumberAnimation { id: line; target: v; property: "beam"; to: 1.6; duration: 520; easing.type: Easing.OutCubic }
    Timer { id: soon; interval: 480; onTriggered: v.reveal() }
}
