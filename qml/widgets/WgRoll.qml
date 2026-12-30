import QtQuick
import qs.qml.core

// текст, символи якого перекочуються, коли змінюються
Row {
    id: r
    property string text
    property int size: 90
    property int weight: Font.Bold
    property string family: Qt.application.font.family
    property color color: Theme.text
    Repeater {
        model: r.text.length
        Item {
            id: d
            required property int index
            readonly property string ch: r.text.charAt(index)
            property string seen
            width: ch === ":" ? r.size * 0.32 : m.advanceWidth; height: m.height; clip: true
            TextMetrics { id: m; text: "0"; font: n.font }
            Component.onCompleted: seen = ch
            onChChanged: if (seen) roll.restart()
            Text { id: n; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: d.seen; color: r.color; textFormat: Text.PlainText; font { family: r.family; pixelSize: r.size; weight: r.weight } }
            SequentialAnimation {
                id: roll
                NumberAnimation { target: n; property: "y"; to: -d.height; duration: 220; easing.type: Easing.InCubic }
                ScriptAction { script: { d.seen = d.ch; n.y = d.height } }
                NumberAnimation { target: n; property: "y"; to: 0; duration: 460; easing.type: Easing.OutBack }
            }
        }
    }
}
