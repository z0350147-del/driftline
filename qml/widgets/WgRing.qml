import QtQuick
import QtQuick.Shapes
import qs.qml.core

// кільце прогресу, що плавно добігає до значення
Item {
    id: r
    property real value: 0
    property real thick: 10
    property real inset: 0
    property color tint
    property color track: Theme.fade(0.1)
    property real calm: 0          // менші за це зміни показуємо одразу, без анімації
    property bool live: true
    property bool ready: false
    property real shown: 0
    function put() {
        const v = Math.max(0, Math.min(1, value))
        if (live && visible && !Screens.hidden && Math.abs(v - shown) > calm) { go.to = v; go.restart() } else { go.stop(); shown = v }
    }
    onValueChanged: if (ready) put()
    Component.onCompleted: { ready = true; put() }
    NumberAnimation { id: go; target: r; property: "shown"; duration: 300 }   // лінійно й довше за замір: без зупинок між ними
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; strokeWidth: r.thick; strokeColor: r.track
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.width / 2 - r.inset - r.thick / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            fillColor: "transparent"; strokeWidth: r.thick; strokeColor: r.shown > 0.004 ? r.tint : "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.width / 2 - r.inset - r.thick / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 359.9 * r.shown }
        }
    }
}
