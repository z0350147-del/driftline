import QtQuick
import QtQuick.Shapes

// дві комети навколо аватара на замку
// кільця стоять на місці, рухаються тільки кружечки, тому воно легке й плавне
Item {
    id: logo
    property color c1: "#a78bfa"
    property color c2: "#2dd4bf"
    property real t: 0
    readonly property real p: t * 2 * Math.PI
    readonly property real pulse: 0.5 + 0.5 * Math.sin(p * 2)
    width: 200; height: 200
    NumberAnimation on t { from: 0; to: 1; duration: 6000; loops: Animation.Infinite; running: logo.visible }

    component Dot: Rectangle {
        property real cx: 100
        property real cy: 100
        property real r: 5
        x: cx - r; y: cy - r; width: r * 2; height: r * 2; radius: r
        antialiasing: true
    }

    component Orbit: Item {
        id: orb
        property real tilt
        property color color
        property real head
        anchors.fill: parent

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            rotation: orb.tilt * 180 / Math.PI
            opacity: 0.3
            ShapePath {
                fillColor: "transparent"; strokeWidth: 1.5; strokeColor: orb.color
                PathAngleArc { centerX: 100; centerY: 100; radiusX: 86; radiusY: 34; startAngle: 0; sweepAngle: 360 }
            }
        }
        // хвіст і голова комети
        Repeater {
            model: 36
            Dot {
                required property int index
                readonly property real k: index / 35              // 0 кінець хвоста, 1 голова
                readonly property real q: orb.head - 1.8 * (1 - k)
                readonly property real ex: 86 * Math.cos(q)
                readonly property real ey: 34 * Math.sin(q)
                cx: 100 + ex * Math.cos(orb.tilt) - ey * Math.sin(orb.tilt)
                cy: 100 + ex * Math.sin(orb.tilt) + ey * Math.cos(orb.tilt)
                r: index === 35 ? 5 : 0.8 + 2.8 * k
                color: orb.color
                opacity: index === 35 ? 1 : 0.04 + 0.42 * k
            }
        }
        Dot {
            readonly property real ex: 86 * Math.cos(orb.head)
            readonly property real ey: 34 * Math.sin(orb.head)
            cx: 100 + ex * Math.cos(orb.tilt) - ey * Math.sin(orb.tilt)
            cy: 100 + ex * Math.sin(orb.tilt) + ey * Math.cos(orb.tilt)
            r: 11; color: orb.color; opacity: 0.18
        }
    }

    Item {
        width: 200; height: 200
        transformOrigin: Item.TopLeft
        scale: logo.width / 200

        Orbit { tilt: -0.6; color: logo.c1; head: logo.p }
        Orbit { tilt: 0.6; color: logo.c2; head: logo.p * 2 + 3 }

        // ядро, що «дихає»
        Dot { r: 30 + 10 * logo.pulse; color: logo.c1; opacity: 0.12 }
        Dot { r: 23 + 5 * logo.pulse; color: logo.c2; opacity: 0.22 }
        Dot {
            r: 15 + 3 * logo.pulse
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: logo.c1 }
                GradientStop { position: 1; color: logo.c2 }
            }
        }
    }
}
