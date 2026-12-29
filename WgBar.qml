import QtQuick

// смужка прогресу з відблиском, що пробігає
Rectangle {
    id: b
    property real value: 0
    property color tint
    property bool live: true
    height: 10; radius: height / 2; color: Theme.fade(0.1)
    Rectangle {
        id: f
        property real shown: 0
        Component.onCompleted: shown = Qt.binding(() => Math.max(0, Math.min(1, b.value)))
        Behavior on shown { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
        width: Math.max(b.height, b.width * shown); height: b.height; radius: b.radius; color: b.tint; clip: true
        Rectangle {
            width: 40; height: parent.height; rotation: 0; opacity: 0.35
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.5; color: "#ffffff" } GradientStop { position: 1; color: "transparent" } }
            SequentialAnimation on x {
                running: b.live && b.visible; loops: Animation.Infinite
                NumberAnimation { from: -40; to: b.width; duration: 1500; easing.type: Easing.InOutSine }
                PauseAnimation { duration: 3500 }
            }
        }
    }
}
