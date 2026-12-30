import QtQuick
import qs.qml.core

// смужка прогресу з відблиском, що пробігає
Rectangle {
    id: b
    property real value: 0
    property color tint
    property bool live: true
    property real calm: 0          // менші за це зміни показуємо одразу
    property bool ready: false
    onValueChanged: if (ready) f.put()
    height: 10; radius: height / 2; color: Theme.fade(0.1)
    Rectangle {
        id: f
        property real shown: 0
        // невидима смужка (інший вигляд віджета) не анімується: інакше перемальовувалось би все вікно
        function put() {
            const v = Math.max(0, Math.min(1, b.value))
            if (b.visible && Math.abs(v - shown) > b.calm) { go.to = v; go.restart() } else { go.stop(); shown = v }
        }
        Component.onCompleted: { b.ready = true; put() }
        NumberAnimation { id: go; target: f; property: "shown"; duration: b.calm > 0 ? 450 : 900; easing.type: Easing.OutCubic }
        width: Math.max(b.height, b.width * shown); height: b.height; radius: b.radius; color: b.tint; clip: true
        Rectangle {
            width: 40; height: parent.height; rotation: 0; opacity: 0.35; visible: !Load.heavy
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.5; color: "#ffffff" } GradientStop { position: 1; color: "transparent" } }
            SequentialAnimation on x {
                running: b.live && b.visible && !Load.heavy; loops: Animation.Infinite
                NumberAnimation { from: -40; to: b.width; duration: 1500; easing.type: Easing.InOutSine }
                PauseAnimation { duration: 3500 }
            }
        }
    }
}
