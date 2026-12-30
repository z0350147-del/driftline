import QtQuick

// рядок вітання: літери спливають хвилею, а потім разом здіймаються й тануть
Item {
    id: h
    property string text
    property int size: 60
    property color color: "#ffffff"
    property bool shown: false
    property int step: 34
    property bool heavy: true
    implicitWidth: full.implicitWidth; implicitHeight: full.implicitHeight
    Text { id: full; visible: false; text: h.text; textFormat: Text.PlainText; font { pixelSize: h.size; weight: h.heavy ? Font.DemiBold : Font.Normal; letterSpacing: h.heavy ? 0 : h.size * 0.04 } }
    transform: Translate { y: h.gone * -h.size * 0.7 }
    property real gone: 0
    onShownChanged: if (!shown) out.start()
    NumberAnimation { id: out; target: h; property: "gone"; to: 1; duration: 460; easing.type: Easing.InCubic }
    opacity: 1 - gone
    Repeater {
        model: h.text.length
        Text {
            id: ch
            required property int index
            property real k: 0
            TextMetrics { id: before; font: full.font; text: h.text.slice(0, ch.index) }
            x: before.advanceWidth
            text: h.text.charAt(index); color: h.color; textFormat: Text.PlainText; font: full.font
            opacity: Math.min(1, k)
            transform: Translate { y: (1 - ch.k) * h.size * 0.8 }
            SequentialAnimation {
                running: h.shown
                PauseAnimation { duration: ch.index * h.step }
                NumberAnimation { target: ch; property: "k"; to: 1; duration: 760; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
            }
        }
    }
}
