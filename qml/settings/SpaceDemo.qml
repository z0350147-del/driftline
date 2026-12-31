import Quickshell.Widgets
import QtQuick
import qs.qml.core
import "spaces.js" as Spaces

// маленький екран, на якому два робочі столи змінюють один одного
ClippingRectangle {
    id: d
    property var cfg
    property var anim: ({ on: false })
    property bool run: false
    property int cur: 0
    property real t: 0
    readonly property int hold: 550
    readonly property real span: Spaces.length(anim)
    readonly property bool moving: run && anim.on && t > hold && t < hold + span
    readonly property real done: moving ? Spaces.progress(anim, t - hold) : 0
    radius: 10; color: Theme.fade(0.09)
    onRunChanged: { cur = 0; t = run ? hold * 0.7 : 0 }
    onAnimChanged: if (run) t = hold * 0.7

    FrameAnimation {
        running: d.run && d.visible && (d.anim.on || d.anim.preset === "off")
        onTriggered: {
            d.t += Math.min(frameTime, 0.05) * 1000
            if (d.t >= d.hold + d.span) { d.cur = 1 - d.cur; d.t = 0 }
        }
    }

    Repeater {
        model: 2
        Item {
            id: desk
            required property int index
            readonly property bool incoming: index !== d.cur
            readonly property var at: d.moving ? Spaces.frame(incoming ? d.anim.in : d.anim.out, incoming, d.cur === 0, d.done, d.width, d.height) : ({ x: 0, y: 0, a: 1 })
            width: d.width; height: d.height
            visible: d.moving || !incoming
            x: at.x; y: at.y; opacity: at.a; z: incoming ? 1 : 0
            readonly property real g: Math.max(3, d.width / 36)
            readonly property color ink: index === 0 ? d.cfg.color1 : d.cfg.color2
            readonly property var boxes: index === 0 ? [[0, 0, 0.5, 1], [0.5, 0, 0.5, 1]] : [[0, 0, 0.62, 1], [0.62, 0, 0.38, 0.5], [0.62, 0.5, 0.38, 0.5]]
            Repeater {
                model: desk.boxes
                Rectangle {
                    required property var modelData
                    x: desk.g / 2 + modelData[0] * (d.width - desk.g) + desk.g / 2; y: desk.g / 2 + modelData[1] * (d.height - desk.g) + desk.g / 2
                    width: modelData[2] * (d.width - desk.g) - desk.g; height: modelData[3] * (d.height - desk.g) - desk.g
                    radius: desk.g; color: Qt.tint(Theme.bg, Qt.alpha(desk.ink, 0.45)); border { width: 1; color: desk.ink }
                }
            }
            T { x: desk.g * 3; y: desk.g * 2.5; text: desk.index + 1; font { pixelSize: Math.max(10, d.height / 7); bold: true } }
        }
    }
    Icon { anchors.centerIn: parent; visible: d.anim.preset === "default"; width: Math.min(26, d.height / 2.5); height: width; name: "restart"; opacity: 0.8 }
}
