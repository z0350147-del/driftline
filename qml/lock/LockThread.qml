import QtQuick
import QtQuick.Shapes

// одна стрічка нитки
Shape {
    id: th
    property var line
    property real w
    property real phase: 0
    property real speed: 1
    anchors.fill: parent
    ShapePath {
        strokeWidth: -1; strokeColor: "transparent"
        fillGradient: LinearGradient {
            x1: 0; x2: th.width
            GradientStop { position: 0; color: th.line.c2 }
            GradientStop { position: 0.5; color: th.line.c1 }
            GradientStop { position: 1; color: th.line.c2 }
        }
        PathPolyline { path: th.line.ribbon(th.w, th.phase, th.speed) }
    }
}
