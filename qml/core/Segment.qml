import QtQuick

// вибір одного з кількох: плашка перетікає до нового варіанта
Rectangle {
    id: g
    property var cfg
    property var model: []          // [[підпис, значення], …]
    property var value
    property int tall: 34           // висота плашки
    signal picked(var value)
    readonly property int at: model.findIndex(m => m[1] === value || (typeof value === "number" && typeof m[1] === "number" && Math.abs(m[1] - value) < 0.06))
    readonly property Item cur: row.width > 0 && at >= 0 ? rep.itemAt(at) : null
    implicitWidth: row.width + 8; implicitHeight: tall + 8; radius: height / 2; color: Theme.fade(0.08)
    Rectangle {
        id: mark
        property real head: g.cur ? g.cur.x : 0
        property real tail: g.cur ? g.cur.x + g.cur.width : 0
        property bool up: false
        Timer { interval: 60; running: g.visible; onTriggered: mark.up = true }
        Behavior on head { enabled: mark.up; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
        Behavior on tail { enabled: mark.up; NumberAnimation { duration: 380 * Load.k; easing.type: Load.back; easing.overshoot: 1.1 } }
        x: 4 + head; y: 4; width: Math.max(30, tail - head); height: g.tall; radius: height / 2; color: g.cfg.color1; visible: !!g.cur
    }
    Row {
        id: row
        x: 4; y: 4; spacing: 2
        Repeater {
            id: rep
            model: g.model
            Item {
                id: it
                required property var modelData
                required property int index
                width: cap.implicitWidth + (g.tall < 34 ? 22 : 26); height: g.tall
                Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.fade(0.08); opacity: ma.containsMouse && g.at !== it.index ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 150 * Load.k } } }
                T { id: cap; anchors.centerIn: parent; text: it.modelData[0]; color: g.at === it.index ? Theme.bg : Theme.text; Behavior on color { ColorAnimation { duration: 200 * Load.k } } scale: ma.pressed ? 0.92 : 1; Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } } }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); g.picked(it.modelData[1]) } }
            }
        }
    }
}
