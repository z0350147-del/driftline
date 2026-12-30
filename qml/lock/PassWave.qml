import QtQuick

// хвиля: смужки дихають, від нового символу біжить сплеск
PassBase {
    id: w
    pitch: 18
    property bool soft: false       // стирання: сплеск слабший
    onHit: more => { soft = !more; splash.restart() }
    property real phase: 0
    NumberAnimation on phase { running: w.visible && w.count > 0; from: 0; to: Math.PI * 2; duration: 2600; loops: Animation.Infinite }
    // сплеск від щойно набраного символу біжить назад по хвилі
    property real run: 1
    NumberAnimation { id: splash; target: w; property: "run"; from: 0; to: 1; duration: 620; easing.type: Easing.OutQuad }
    function bump(i) { const d = count - 1 - i - run * 9; return Math.exp(-d * d / 2.2) * (1 - run) * (soft ? 0.45 : 1) }

    Repeater {
        model: 32
        Item {
            id: bar
            required property int index
            readonly property bool on: index < w.count
            readonly property real kick: on && w.run < 1 ? w.bump(index) : 0
            readonly property real calm: on ? 20 + 9 * Math.sin(w.phase - index * 0.75) : 20
            readonly property real wild: on && w.hot > 0 ? 11 + 38 * Math.pow(Math.max(0, Math.sin(w.rush - index * 0.55)), 2) : 0
            property real p: on ? 1 : 0
            Behavior on p { NumberAnimation { duration: bar.on ? 360 : w.bad ? 460 : 170; easing.type: bar.on ? Easing.OutBack : w.bad ? Easing.InCubic : Easing.OutCubic; easing.overshoot: 2.4 } }
            // з-під курсора нова смужка виростає на місці, решта посувається
            x: w.start + index * w.step + w.step / 2; y: w.height / 2
            Behavior on x { enabled: bar.p > 0.05; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            visible: p > 0.01 && !w.blind
            Rectangle {
                readonly property real tall: Math.max(4, (bar.calm * (1 - w.hot) + bar.wild * w.hot + 26 * bar.kick) * (w.bad && !bar.on ? 1 : Math.max(0, bar.p)))
                anchors.horizontalCenter: parent.horizontalCenter
                width: 7 + (w.step + 1 - 7) * w.melt; height: tall + (4 - tall) * w.melt; radius: Math.min(width, height) / 2
                // осипаються: кожна у свій бік і зі своєю швидкістю
                readonly property real drop: w.bad && !bar.on ? 1 - bar.p : 0
                y: -height / 2 + drop * (34 + bar.index * 7 % 5 * 8)
                rotation: drop * ((bar.index * 37) % 7 - 3) * 30
                opacity: Math.min(1, bar.p * 1.4)
                color: w.good || w.bad ? w.ink(bar.index) : Qt.tint(w.blend(bar.index), Qt.rgba(1, 1, 1, Math.min(0.85, bar.kick)))
                Rectangle { z: -1; anchors.centerIn: parent; width: parent.width + 8; height: parent.height + 8; radius: Math.min(width, height) / 2; color: parent.color; opacity: 0.16 + 0.2 * bar.kick }
            }
        }
    }
}
