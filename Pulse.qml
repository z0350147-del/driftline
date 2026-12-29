import QtQuick

// хвиля від кнопки при натисканні
Rectangle {
    id: p
    property color tint: Theme.text
    function hit() { wave.restart() }
    anchors.fill: parent
    radius: parent.radius
    color: "transparent"
    border { width: 2; color: tint }
    opacity: 0
    ParallelAnimation {
        id: wave
        NumberAnimation { target: p; property: "scale"; from: 1; to: 1.28; duration: 420; easing.type: Easing.OutCubic }
        NumberAnimation { target: p; property: "opacity"; from: 0.9; to: 0; duration: 420 }
    }
}
