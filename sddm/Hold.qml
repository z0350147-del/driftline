import QtQuick
import QtQuick.Shapes

// дія, яку треба втримати: кільце замикається, і аж тоді вона стається
Item {
    id: h
    property string path
    property string label
    property string face
    property color tint
    property color paper
    property color ink
    property bool keyed: false
    property real fill: 0
    readonly property bool held: m.pressed && m.containsMouse || keyed
    signal done()
    signal tapped()
    width: 124; height: 104
    onHeldChanged: if (held) { back.stop(); go.duration = Math.max(1, 1100 * (1 - fill)); go.restart() } else if (fill < 1) { go.stop(); if (fill < 0.3) tapped(); back.restart() }
    NumberAnimation { id: go; target: h; property: "fill"; to: 1; onFinished: { h.done(); back.restart() } }
    NumberAnimation { id: back; target: h; property: "fill"; to: 0; duration: 320; easing.type: Easing.OutCubic }
    onActiveFocusChanged: if (!activeFocus) keyed = false
    onEnabledChanged: if (!enabled) keyed = false
    Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (!e.isAutoRepeat) keyed = true; e.accepted = true } }
    Keys.onReleased: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (!e.isAutoRepeat) keyed = false; e.accepted = true } }

    Rectangle {
        id: disc
        anchors.horizontalCenter: parent.horizontalCenter; y: 36 - height / 2
        width: h.held ? 64 : m.containsMouse || h.activeFocus ? 76 : 72; height: width; radius: width / 2; color: h.paper
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        Rectangle { anchors.fill: parent; radius: width / 2; color: h.tint; opacity: h.fill > 0 ? 0.25 + 0.75 * h.fill : m.containsMouse || h.activeFocus ? 0.25 : 0; Behavior on opacity { enabled: h.fill === 0; NumberAnimation { duration: 160 } } }
        Glyph { anchors.centerIn: parent; width: 26; height: 26; path: h.path; tint: h.fill > 0.5 ? "#101014" : h.ink }
    }
    Shape {
        x: h.width / 2 - 44; y: 36 - 44; width: 88; height: 88; visible: h.fill > 0; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: h.tint; strokeWidth: 5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 44; centerY: 44; radiusX: 41; radiusY: 41; startAngle: -90; sweepAngle: 360 * h.fill } }
    }
    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 84; width: parent.width; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; text: h.label; color: h.ink; font { family: h.face; pixelSize: 14; bold: true } }
    MouseArea { id: m; x: 62 - width / 2; y: -6; width: 84; height: 84; hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
}
