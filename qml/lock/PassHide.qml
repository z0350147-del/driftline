import QtQuick
import QtQuick.Shapes
import qs.qml.core

// без сліду: одне кільце, що здригається від кожної клавіші. Скільки символів, не видно зовсім
PassBase {
    id: w
    caret: false
    property real turn: 0
    Behavior on turn { NumberAnimation { duration: 420 * Load.k; easing.type: Load.back; easing.overshoot: 2 } }
    property real there: length > 0 || good ? 1 : 0
    Behavior on there { NumberAnimation { duration: w.there ? 320 : 420; easing.type: w.there ? Easing.OutBack : Easing.InBack } }
    onHit: more => { turn += more ? 75 : -75; echo.restart() }
    Item {
        anchors.centerIn: parent; width: 46; height: 46; visible: w.there > 0.01 && !w.blind; scale: Math.max(0, w.there) * (1 + 0.12 * w.melt); opacity: Math.min(1, Math.max(0, w.there * 1.5))
        Rectangle { id: wave; anchors.centerIn: parent; width: 46; height: width; radius: width / 2; color: "transparent"; opacity: 0; border { width: 2; color: w.ink(0) } }
        ParallelAnimation {
            id: echo
            NumberAnimation { target: wave; property: "width"; from: 40; to: 104; duration: 560; easing.type: Easing.OutCubic }
            NumberAnimation { target: wave; property: "opacity"; from: 0.8; to: 0; duration: 560 }
        }
        Rectangle { anchors.fill: parent; radius: 23; color: "transparent"; border { width: 4; color: w.good ? w.ok : w.bad ? w.no : "#2effffff" } }
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; visible: !w.good && !w.bad
            rotation: w.turn + w.rush * 180 / Math.PI * (w.busy ? 1 : 0)
            ShapePath { fillColor: "transparent"; strokeColor: w.a; strokeWidth: 4; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 23; centerY: 23; radiusX: 21; radiusY: 21; startAngle: -90; sweepAngle: 100 } }
            ShapePath { fillColor: "transparent"; strokeColor: w.b; strokeWidth: 4; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 23; centerY: 23; radiusX: 21; radiusY: 21; startAngle: 90; sweepAngle: 100 } }
        }
        Icon { anchors.centerIn: parent; width: 22; height: 22; name: w.good ? "check" : "lock"; tint: w.good ? w.ok : w.bad ? w.no : "#ffffff" }
    }
}
