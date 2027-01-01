import QtQuick
import Quickshell.Widgets

// кнопка, яку треба затиснути: випадковий клац нічого не робить
Item {
    id: b
    property var cfg
    property string label
    property string icon
    property int size: 14
    property bool busy: false       // уже працює: заповнення показує поступ
    property real progress: 0
    property color ink: Theme.text
    property real k: 0
    readonly property bool holding: m.pressed
    signal held()
    implicitWidth: line.width + 40; implicitHeight: 44
    onBusyChanged: if (!busy) { flow.stop(); drain.restart() } else { drain.stop(); flow.to = progress; flow.restart() }
    onProgressChanged: if (busy) { flow.to = progress; flow.restart() }
    NumberAnimation { id: flow; target: b; property: "k"; duration: 1800; easing.type: Easing.OutCubic }
    NumberAnimation {
        id: fill
        property bool done: false
        target: b; property: "k"; to: 1; easing.type: Easing.InOutSine
        onFinished: if (m.pressed && !b.busy) { done = true; Sfx.hold(false); Sfx.play("on"); b.held() }
    }
    NumberAnimation { id: drain; target: b; property: "k"; to: 0; duration: 340; easing.type: Easing.OutCubic }

    // просто клацнули: підказуємо
    property bool tip: false
    Timer { id: calm; interval: 1500; onTriggered: b.tip = false }
    SequentialAnimation {
        id: nudge
        NumberAnimation { target: sh; property: "x"; to: 5; duration: 60 } NumberAnimation { target: sh; property: "x"; to: -5; duration: 90 }
        NumberAnimation { target: sh; property: "x"; to: 0; duration: 260; easing.type: Easing.OutBack }
    }
    transform: Translate { id: sh }
    scale: m.pressed && !busy ? 0.96 : m.containsMouse && !busy ? 1.03 : 1
    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

    component Line: Row {
        property color ink
        anchors.verticalCenter: parent.verticalCenter; spacing: 8
        Icon { visible: b.icon !== "" && !b.tip; anchors.verticalCenter: parent.verticalCenter; width: b.size + 4; height: width; name: b.icon; tint: parent.ink }
        T { anchors.verticalCenter: parent.verticalCenter; text: b.tip ? L.t("Затисни й тримай") : b.label; color: parent.ink; font { pixelSize: b.tip ? Math.min(b.size, 13) : b.size; bold: true } }
    }
    ClippingRectangle {
        anchors.fill: parent; radius: height / 2; color: Qt.alpha(b.cfg.color1, 0.3)
        Line { id: line; ink: b.ink; x: (b.width - width) / 2 }
        // залита частина має свій колір тексту, тому напис читається завжди
        Rectangle {
            height: parent.height; width: b.width * b.k; clip: true; color: b.cfg.color1
            Line { ink: Theme.bg; x: line.x }
        }
    }
    MouseArea {
        id: m
        anchors.fill: parent; hoverEnabled: true; enabled: !b.busy
        onPressed: { fill.done = false; b.tip = false; drain.stop(); fill.duration = Math.max(80, 1100 * (1 - b.k)); fill.restart(); Sfx.hold(true) }
        onReleased: { Sfx.hold(false); if (fill.done) { if (!b.busy) drain.restart() } else { const brief = b.k < 0.25; fill.stop(); drain.restart(); if (brief) { b.tip = true; calm.restart(); nudge.restart() } } }
        onCanceled: { Sfx.hold(false); fill.stop(); if (!b.busy) drain.restart() }
    }
}
