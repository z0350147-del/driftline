import QtQuick

// сніг і гірлянда, лампочки миготять по черзі
Item {
    id: deco
    height: 26
    Rectangle { x: 14; width: parent.width - 28; height: 4; radius: 2; color: "#e8eefc" }
    Rectangle { x: 18; y: 9; width: parent.width - 36; height: 2; color: "#2f7d4f" }
    Repeater {
        model: Math.max(0, Math.floor((deco.width - 40) / 30))
        Rectangle {
            id: bulb
            required property int index
            readonly property color tone: ["#ff5c6c", "#ffc857", "#4fd08a", "#6ea8ff"][index % 4]
            x: 24 + index * 30; y: 10 + (index % 2) * 3; width: 7; height: 9; radius: 4; color: tone
            Rectangle { anchors.centerIn: parent; width: 17; height: 17; radius: 9; color: bulb.tone; opacity: 0.25; z: -1 }
            SequentialAnimation on opacity {
                loops: Animation.Infinite
                PauseAnimation { duration: (bulb.index % 4) * 350 }
                NumberAnimation { to: 0.35; duration: 500 }
                NumberAnimation { to: 1; duration: 500 }
                PauseAnimation { duration: 700 }
            }
        }
    }
}
