import QtQuick
import qs.qml.core

// перше знайомство: чотири сцени, далі вода сходить і відкриває стіл. Клац або Esc пропускає
Item {
    id: v
    property color accent: "#d3b0ff"
    readonly property color second: Qt.hsla((accent.hslHue + 0.86) % 1, 0.8, 0.68, 1)
    property int scene: -1
    property real open: 0
    property bool leaving: false
    signal reveal()
    signal done()
    signal sound()
    function skip() { if (leaving) return; story.stop(); leaving = true; scene = 9; ending.start() }

    ShaderEffect {
        anchors.fill: parent
        property real open: v.open
        property real beam: 0
        property real mode: 0
        property real t: 0
        property size res: Qt.size(width, height)
        property color accent: v.accent
        fragmentShader: "../../shaders/veil.frag.qsb"
        NumberAnimation on t { from: 0; to: 30; duration: 30000 }
    }
    ShaderEffect {
        id: line
        anchors.fill: parent
        property real grow: 0
        property real amp: 0.01
        property real y0: 0.62
        property real t: 0
        property size res: Qt.size(width, height)
        property color accent: v.accent
        property color second: v.second
        fragmentShader: "../../shaders/hello.frag.qsb"
        opacity: v.leaving ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 500 * Load.k } }
        NumberAnimation on t { from: 0; to: 30; duration: 30000 }
        NumberAnimation on grow { from: 0; to: 1; duration: 2200; easing.type: Easing.InOutCubic }
        // кожна сцена трохи хитає воду
        Behavior on amp { NumberAnimation { duration: 1500 * Load.k; easing.type: Load.back } }
        Behavior on y0 { NumberAnimation { duration: 1600 * Load.k; easing.type: Easing.InOutCubic } }
    }

    HelloText { x: (v.width - width) / 2; y: v.height * 0.4 - height / 2; text: "Hey."; size: 104; step: 90; shown: v.scene === 0 }
    HelloText { x: (v.width - width) / 2; y: v.height * 0.4 - height / 2; text: "This is your desktop now."; size: 72; shown: v.scene === 1 }

    // ── лого ──
    Item {
        id: brand
        readonly property bool on: v.scene === 2
        anchors.horizontalCenter: parent.horizontalCenter; y: v.height * 0.4 - 190; width: 600; height: 420
        opacity: on ? 1 : 0; scale: on ? 1 : v.scene > 2 ? 1.12 : 0.7
        Behavior on opacity { NumberAnimation { duration: 480 * Load.k } }
        Behavior on scale { NumberAnimation { duration: 950 * Load.k; easing.type: Load.back } }
        Repeater {
            model: 3
            Rectangle {
                id: wave
                required property int index
                property real k: 0
                anchors.centerIn: mark; width: 210 + 620 * k; height: width; radius: width / 2; color: "transparent"
                border { width: 2; color: v.accent }
                opacity: k > 0 ? (1 - k) * 0.5 : 0
                SequentialAnimation { running: brand.on; PauseAnimation { duration: 260 + wave.index * 300 } NumberAnimation { target: wave; property: "k"; from: 0; to: 1; duration: 1900; easing.type: Easing.OutCubic } }
            }
        }
        Logo { id: mark; anchors.horizontalCenter: parent.horizontalCenter; width: 220; height: 220; c1: v.accent; running: brand.opacity > 0 }
        Loader { active: v.scene >= 2; anchors.horizontalCenter: parent.horizontalCenter; y: 250; sourceComponent: Wordmark { size: 62 } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 344; text: "an animated shell for " + Wm.title; color: "#ffffff"; opacity: brand.on ? 0.6 : 0; font.pixelSize: 20; Behavior on opacity { SequentialAnimation { PauseAnimation { duration: 900 * Load.k } NumberAnimation { duration: 700 * Load.k } } } }
        onOnChanged: if (on) mark.rise()
    }

    // ── підпис автора ──
    HelloText { id: by; x: (v.width - width) / 2; y: v.height * 0.36 - height / 2; text: "Shell built for you by"; size: 30; heavy: false; color: "#ccffffff"; step: 26; shown: v.scene >= 3 && v.scene <= 5 }
    HelloText { id: author; x: (v.width - width) / 2; y: v.height * 0.36 + 28; text: "Zhenya_top4k"; size: 92; color: v.accent; step: 60; shown: v.scene === 4 || v.scene === 5; scale: v.scene === 5 ? 1.05 : 1; Behavior on scale { NumberAnimation { duration: 2200 * Load.k; easing.type: Easing.OutCubic } } }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
        text: "click to skip"; color: "#ffffff"; font.pixelSize: 14; opacity: v.scene >= 1 && v.scene < 4 ? 0.3 : 0
        Behavior on opacity { NumberAnimation { duration: 700 * Load.k } }
    }

    component Go: ScriptAction { property int n; property real a; property real y: 0.62; script: { v.scene = n; line.amp = a; line.y0 = y } }
    SequentialAnimation {
        id: story
        running: true
        ScriptAction { script: v.sound() }
        PauseAnimation { duration: 700 }
        Go { n: 0; a: 0.03 }
        PauseAnimation { duration: 2000 }
        Go { n: 1; a: 0.05 }
        PauseAnimation { duration: 2650 }
        Go { n: 2; a: 0.085; y: 0.8 }
        PauseAnimation { duration: 4050 }
        Go { n: 3; a: 0.04; y: 0.66 }
        PauseAnimation { duration: 1000 }
        ScriptAction { script: { v.scene = 4; line.amp = 0.07 } }
        PauseAnimation { duration: 900 }
        ScriptAction { script: v.scene = 5 }
        PauseAnimation { duration: 1700 }
        ScriptAction { script: v.skip() }
    }
    SequentialAnimation {
        id: ending
        PauseAnimation { duration: 350 }
        ScriptAction { script: soon.start() }
        NumberAnimation { target: v; property: "open"; to: 1; duration: 1500; easing.type: Easing.InOutCubic }
        ScriptAction { script: v.done() }
    }
    Timer { id: soon; interval: 600; onTriggered: v.reveal() }
}
