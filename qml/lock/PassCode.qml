import QtQuick

// шифр: символ миготить випадковими знаками й завмирає зірочкою. Справжніх літер тут нема
PassBase {
    id: w
    pitch: 24
    readonly property string pool: "01#$%&@?/<>=+{}[]XZKR"
    property int tick: 0
    property int fresh: 0           // ще миготить: скільки тактів лишилось
    onHit: more => { if (more) fresh = 9 }
    onBadChanged: if (bad) fresh = 12
    Timer { interval: 42; repeat: true; running: w.visible && (w.fresh > 0 || w.busy); onTriggered: { w.tick++; if (w.fresh > 0) w.fresh-- } }
    function glyph(i) {
        const age = count - 1 - i
        return busy || bad || fresh > age * 3 && age < 3 ? pool[Math.floor(Math.random() * pool.length)] : "∗"
    }
    Repeater {
        model: 32
        Item {
            id: cell
            required property int index
            readonly property bool on: index < w.count
            property real p: on ? 1 : 0
            Behavior on p { NumberAnimation { duration: cell.on ? 120 : w.bad ? 120 + cell.index % 6 * 80 : 140 } }
            x: w.start + (index + 0.5) * w.step; y: w.height / 2
            Behavior on x { enabled: cell.p > 0.05; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            visible: p > 0.01 && !w.blind; opacity: p
            Text {
                readonly property string sign: { w.tick; return cell.visible ? w.glyph(cell.index) : "" }
                anchors.centerIn: parent; text: sign; textFormat: Text.PlainText
                color: sign === "∗" || w.bad || w.good ? w.ink(cell.index) : "#ffffff"
                font { family: "monospace"; pixelSize: Math.min(28, w.step + 6); bold: true }
            }
        }
    }
}
