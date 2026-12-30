import QtQuick

// крапки: падають зверху й підстрибують
PassBase {
    id: w
    pitch: 28
    Repeater {
        model: 32
        Item {
            id: cell
            required property int index
            readonly property bool on: index < w.count
            property real p: on ? 1 : 0
            property real fall: on ? 0 : 1
            Behavior on p { NumberAnimation { duration: cell.on ? 130 : w.bad ? 420 : 160 } }
            Behavior on fall { enabled: cell.on; NumberAnimation { duration: 480; easing.type: Easing.OutBounce } }
            x: w.start + (index + 0.5) * w.step; y: w.height / 2 - 34 * (on ? fall : 0) - 12 * w.hop(index) + (w.bad && !on ? (1 - p) * 40 : 0)
            Behavior on x { enabled: cell.p > 0.05; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            visible: p > 0.01 && !w.blind; opacity: p
            onOnChanged: if (on) ring.restart()
            Rectangle {
                anchors.centerIn: parent; width: Math.max(6, Math.min(18, w.step - 5)); height: width; radius: width / 2
                color: w.ink(cell.index)
                Rectangle { id: echo; anchors.centerIn: parent; width: parent.width; height: width; radius: width / 2; color: "transparent"; border { width: 2; color: parent.color } opacity: 0 }
                ParallelAnimation {
                    id: ring
                    NumberAnimation { target: echo; property: "width"; from: 14; to: 48; duration: 460; easing.type: Easing.OutCubic }
                    NumberAnimation { target: echo; property: "opacity"; from: 0.8; to: 0; duration: 460 }
                }
            }
        }
    }
}
