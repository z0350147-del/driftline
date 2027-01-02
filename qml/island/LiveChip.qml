import QtQuick
import qs.qml.core

// те, що триває довго, у рядку острова: розмова (хвилька голосу) чи показ екрана (екран зі світлом), і скільки вже
Item {
    id: h
    property bool show
    property bool talk: false
    property real since: 0
    property color tint: talk ? "#30d158" : "#ff6b61"
    property real k: show ? 1 : 0
    property int sec: 0
    Behavior on k { NumberAnimation { duration: 380 * Load.k; easing.type: Load.back; easing.overshoot: 1.6 } }
    width: Math.max(0, pill.width * k); height: 24; visible: k > 0.02
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: h.show; onTriggered: h.sec = Math.max(0, Math.round((Date.now() - h.since) / 1000)) }
    function clock(s) { const m = Math.floor(s / 60), p = n => String(n).padStart(2, "0"); return m >= 60 ? Math.floor(m / 60) + ":" + p(m % 60) + ":" + p(s % 60) : m + ":" + p(s % 60) }
    Rectangle {
        id: pill
        anchors.centerIn: parent; width: line.width + 18; height: 24; radius: 12; color: Qt.alpha(h.tint, 0.2); scale: h.k
        Row {
            id: line
            anchors.centerIn: parent; spacing: 6
            Row {
                visible: h.talk; spacing: 2; height: 14; anchors.verticalCenter: parent.verticalCenter
                Repeater { model: 4
                    Rectangle {
                        id: bar
                        required property int index
                        width: 2.5; height: 4; radius: 1.25; color: h.tint; anchors.verticalCenter: parent.verticalCenter
                        SequentialAnimation on height { running: h.show && h.talk && h.visible; loops: Animation.Infinite; paused: running && Load.heavy
                            PauseAnimation { duration: bar.index * 80 } NumberAnimation { to: 13 - bar.index % 2 * 4; duration: 260; easing.type: Easing.InOutSine } NumberAnimation { to: 4; duration: 320; easing.type: Easing.InOutSine } }
                    } }
            }
            Item {
                visible: !h.talk; width: 17; height: 14; anchors.verticalCenter: parent.verticalCenter
                Icon { anchors.centerIn: parent; width: 17; height: 17; name: "desk"; tint: h.tint }
                Rectangle { x: 6; y: 3; width: 5; height: 5; radius: 2.5; color: h.tint
                    SequentialAnimation on opacity { running: h.show && !h.talk && h.visible; loops: Animation.Infinite; paused: running && Load.heavy; NumberAnimation { to: 0.2; duration: 700; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine } } }
            }
            T { anchors.verticalCenter: parent.verticalCenter; text: h.clock(h.sec); font { pixelSize: 12; bold: true } }
        }
    }
}
