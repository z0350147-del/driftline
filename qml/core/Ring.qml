import QtQuick
import QtQuick.Shapes
Item {
    id: r
    property color tint
    property string name
    property string sub
    property real value: 0
    width: 96; height: 96
    Behavior on value { NumberAnimation { duration: 600 * Load.k; easing.type: Easing.OutCubic } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Theme.fade(0.13); strokeWidth: 7; fillColor: "transparent"
            PathAngleArc { centerX: 48; centerY: 48; radiusX: 42; radiusY: 42; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: r.tint; strokeWidth: 7; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: 48; centerY: 48; radiusX: 42; radiusY: 42; startAngle: -90; sweepAngle: 360 * r.value }
        }
    }
    Column {
        anchors.centerIn: parent
        T { anchors.horizontalCenter: parent.horizontalCenter; text: r.name; opacity: 0.7; font.pixelSize: 11 }
        T { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(r.value * 100) + "%"; color: r.tint; font.pixelSize: 17 }
        T { anchors.horizontalCenter: parent.horizontalCenter; text: r.sub; opacity: 0.6; font.pixelSize: 10 }
    }
}
