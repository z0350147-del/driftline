import QtQuick

// лінія: росте з кожним символом, а скільки їх точно, не видно
PassBase {
    id: w
    caret: false
    readonly property real full: width - 40
    property real grow: good ? 1 : length > 0 ? 1 - Math.exp(-length / 8) : 0
    Behavior on grow { NumberAnimation { duration: w.good ? 420 : w.length ? 340 : 460; easing.type: w.good ? Easing.InOutCubic : w.length ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.6 } }
    property real flash: 0
    NumberAnimation { id: spark; target: w; property: "flash"; from: 1; to: 0; duration: 460; easing.type: Easing.OutCubic }
    onHit: spark.restart()
    Rectangle { x: 20; anchors.verticalCenter: parent.verticalCenter; width: w.full; height: 6; radius: 3; color: "#ffffff"; opacity: w.grow > 0.005 && !w.blind ? 0.1 : 0; Behavior on opacity { NumberAnimation { duration: 200 } } }
    Rectangle {
        id: bar
        x: 20; anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, Math.min(1, w.grow)) * w.full; height: 6 + 4 * w.flash; radius: height / 2; visible: width > 1 && !w.blind
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: w.ink(0) } GradientStop { position: 1; color: w.good ? w.ok : w.bad ? w.no : w.b } }
        // відблиск, поки перевіряємо
        Rectangle { visible: w.hot > 0; width: Math.min(60, parent.width); height: parent.height; radius: height / 2; color: "#ffffff"; opacity: 0.75 * w.hot; x: (parent.width - width) * (0.5 - 0.5 * Math.cos(w.rush)) }
    }
    Repeater {
        model: [[46, 0.1], [30, 0.22], [16, 1]]
        Rectangle {
            required property var modelData
            readonly property real s: modelData[0] * (modelData[1] === 1 ? 1 + 0.3 * w.flash : 0.7 + 0.7 * w.flash)
            visible: bar.visible; width: s; height: s; radius: s / 2; x: bar.x + bar.width - s / 2; y: (w.height - s) / 2
            color: modelData[1] === 1 ? Qt.tint(w.good ? w.ok : w.bad ? w.no : w.b, Qt.rgba(1, 1, 1, 0.35 + 0.5 * w.flash)) : w.good ? w.ok : w.bad ? w.no : w.b; opacity: modelData[1]
        }
    }
}
