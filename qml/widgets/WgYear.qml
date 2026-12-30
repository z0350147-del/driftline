import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property real dayK: (s.now.getHours() * 60 + s.now.getMinutes()) / 1440
    readonly property int len: new Date(s.now.getFullYear(), s.now.getMonth() + 1, 0).getDate()
    readonly property int all: Math.round((new Date(s.now.getFullYear() + 1, 0, 1) - new Date(s.now.getFullYear(), 0, 1)) / 86400000)
    readonly property int nth: Math.round((new Date(s.now.getFullYear(), s.now.getMonth(), s.now.getDate()) - new Date(s.now.getFullYear(), 0, 1)) / 86400000)
    readonly property real yearK: (nth + dayK) / all
    Column {
        visible: v.look === "bars"; anchors.centerIn: parent; width: 252; spacing: 14
        Repeater { model: [[L.t("День"), v.dayK], [v.cap(v.uk.standaloneMonthName(v.s.now.getMonth())), (v.s.now.getDate() - 1 + v.dayK) / v.len], [String(v.s.now.getFullYear()), v.yearK]]
            Item { id: pr; required property var modelData; width: 252; height: 34
                T { text: pr.modelData[0]; font.bold: true } T { anchors.right: parent.right; text: Math.floor(pr.modelData[1] * 100) + "%"; opacity: 0.65 }
                WgBar { y: 23; width: 252; tint: v.accent; value: pr.modelData[1]; live: v.live } } }
    }
    WgRing { visible: v.look === "ring"; anchors.fill: parent; inset: 14; thick: 12; tint: v.accent; value: v.yearK
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: -10; text: Math.floor(v.yearK * 100) + "%"; font { pixelSize: 34; bold: true } }
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: 20; text: v.s.now.getFullYear() + L.t(" рік"); opacity: 0.65 } }
    Item {
        visible: v.look === "dots"; anchors.fill: parent
        T { x: 20; y: 12; text: v.s.now.getFullYear(); font { pixelSize: 15; bold: true } }
        T { anchors.right: parent.right; anchors.rightMargin: 20; y: 14; text: L.t("Лишилось днів: ") + (v.all - v.nth - 1); opacity: 0.65; font.pixelSize: 12 }
        Grid { x: 20; y: 42; rows: 7; flow: Grid.TopToBottom; spacing: 2
            Repeater { model: v.look === "dots" ? v.all : 0
                Rectangle { required property int index; width: 4.8; height: 8; radius: 2; color: index <= v.nth ? v.accent : Theme.fade(0.14)
                    SequentialAnimation on opacity { running: index === v.nth && v.live && v.visible; paused: running && Load.heavy; loops: Animation.Infinite; NumberAnimation { to: 0.2; duration: 700 } NumberAnimation { to: 1; duration: 700 } } } } }
    }
}
