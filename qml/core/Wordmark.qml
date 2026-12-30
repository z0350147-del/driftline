import QtQuick

// назва: літери припливають одна за одною, далі по рівному рядку біжить світло
Item {
    id: w
    property string text: "driftline"
    property int size: 40
    property color color: "#ffffff"
    property bool running: visible
    property real t: 0
    implicitWidth: full.implicitWidth; implicitHeight: full.implicitHeight
    NumberAnimation on t { from: -2; to: w.text.length + 8; duration: 3600; loops: Animation.Infinite; running: w.running; paused: running && Load.heavy }
    Text { id: full; visible: false; text: w.text; font { pixelSize: w.size; weight: Font.DemiBold; letterSpacing: w.size * 0.08 } }
    Repeater {
        model: w.text.length
        Text {
            id: ch
            required property int index
            property real k: 0
            TextMetrics { id: before; font: full.font; text: w.text.slice(0, ch.index) }
            x: before.advanceWidth
            text: w.text.charAt(index); color: w.color; textFormat: Text.PlainText; font: full.font
            opacity: Math.min(1, k) * (0.72 + 0.28 * Math.max(0, 1 - Math.abs(w.t - index) / 2))
            transform: Translate { y: (1 - ch.k) * w.size * 0.9 }
            SequentialAnimation on k {
                PauseAnimation { duration: 250 + ch.index * 55 }
                NumberAnimation { to: 1; duration: 620; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            }
        }
    }
}
