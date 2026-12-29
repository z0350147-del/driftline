import QtQuick
import QtQuick.Shapes

// кільце прогресу, що плавно добігає до значення
Item {
    id: r
    property real value: 0
    property real thick: 10
    property real inset: 0
    property color tint
    property real shown: 0
    Component.onCompleted: shown = Qt.binding(() => Math.max(0, Math.min(1, value)))
    Behavior on shown { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; strokeWidth: r.thick; strokeColor: Theme.fade(0.1)
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.width / 2 - r.inset - r.thick / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            fillColor: "transparent"; strokeWidth: r.thick; strokeColor: r.shown > 0.004 ? r.tint : "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.width / 2 - r.inset - r.thick / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 359.9 * r.shown }
        }
    }
}
