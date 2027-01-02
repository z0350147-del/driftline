import Quickshell
import QtQuick
import qs.qml.core

// кнопка живлення: тримай, поки заливка й кільце не заповняться
Item {
    id: r
    property string label
    property string icon
    property var cmd
    property color tint
    property real done: 0
    width: 92; height: 96
    onDoneChanged: ring.requestPaint()

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 66; height: 66
        scale: m.pressed ? 0.92 : m.containsMouse ? 1.1 : 1
        Behavior on scale { NumberAnimation { duration: 280 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
        Rectangle { anchors.fill: parent; radius: 33; color: "#b30d0b14"; border { width: 1; color: "#33ffffff" } }
        // росте з центру, тому не може вилізти за край
        Rectangle { anchors.centerIn: parent; width: 66 * r.done; height: width; radius: width / 2; color: r.tint }
        Canvas {
            id: ring
            anchors.fill: parent
            onPaint: {
                const c = getContext("2d")
                c.reset()
                if (r.done <= 0) return
                c.lineWidth = 3; c.lineCap = "round"; c.strokeStyle = "#ffffff"
                c.beginPath(); c.arc(33, 33, 31, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * r.done); c.stroke()
            }
        }
        Icon { anchors.centerIn: parent; width: 26; height: 26; name: r.icon; tint: r.done > 0.55 ? "#141019" : "#ffffff" }
        MouseArea {
            id: m; anchors.fill: parent; hoverEnabled: true
            onPressed: { Sfx.hold(true); undo.stop(); go.start() }
            onReleased: { Sfx.hold(false); go.stop(); undo.start() }
            onCanceled: { Sfx.hold(false); go.stop(); undo.start() }
        }
    }
    LockText {
        anchors.horizontalCenter: parent.horizontalCenter; y: 76
        text: m.pressed ? L.t("Тримай… ") + Math.round(r.done * 100) + "%" : r.label
        font.pixelSize: 12; opacity: m.containsMouse ? 1 : 0.75
    }
    NumberAnimation { id: go; target: r; property: "done"; to: 1; duration: 1400; onFinished: { Sfx.hold(false); r.done = 0; Quickshell.execDetached(r.cmd) } }
    NumberAnimation { id: undo; target: r; property: "done"; to: 0; duration: 350; easing.type: Easing.OutCubic }
}
