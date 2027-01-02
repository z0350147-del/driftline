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
    readonly property var today: s.agenda.items && s.agenda.on(s.now)
    readonly property var todo: today.filter(i => !i.done)
    readonly property var next: {
        const n = s.agenda.key(s.now) + Qt.formatTime(s.now, "HH:mm")
        return s.agenda.items.filter(i => !i.done && i.day + (i.time || "99") >= n).sort((a, b) => (a.day + (a.time || "99")).localeCompare(b.day + (b.time || "99")))[0] ?? null
    }
    Item { visible: v.look === "list"; anchors.fill: parent
        T { x: 22; y: 14; text: L.t("Сьогодні"); font { pixelSize: 17; bold: true } }
        Rectangle { anchors.right: parent.right; anchors.rightMargin: 18; y: 13; width: Math.max(26, cn.width + 16); height: 26; radius: 13; color: v.accent; T { id: cn; anchors.centerIn: parent; text: v.todo.length; color: Theme.bg; font.bold: true } }
        T { visible: !v.today.length; anchors.centerIn: parent; text: L.t("Справ немає, відпочивай"); opacity: 0.55 }
        Column { x: 14; y: 50; spacing: 4; Repeater { model: v.today.slice(0, 4)
            Rectangle { id: al; required property var modelData; required property int index; width: 262; height: 38; radius: 13; color: Theme.fade(am.containsMouse ? 0.14 : 0.07); transform: Appear { side: true; from: 30; delay: al.index * 60 }
                Rectangle { x: 10; y: 10; width: 18; height: 18; radius: 9; color: al.modelData.done ? v.accent : "transparent"; border { width: 2; color: v.accent } Behavior on color { ColorAnimation { duration: 200 * Load.k } } }
                T { x: 38; width: 214; anchors.verticalCenter: parent.verticalCenter; maximumLineCount: 1; text: (al.modelData.time ? al.modelData.time + "  " : "") + al.modelData.text; opacity: al.modelData.done ? 0.45 : 1; font.strikeout: al.modelData.done }
                MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: v.s.agenda.toggle(al.modelData.id) } } } } }
    Item { visible: v.look === "next"; anchors.fill: parent
        Rectangle { x: 16; y: 25; width: 60; height: 60; radius: 20; color: Qt.alpha(v.accent, 0.22)
            Icon { id: bl; anchors.centerIn: parent; width: 28; height: 28; name: "bell"; tint: v.accent; transformOrigin: Item.Top
                SequentialAnimation on rotation { running: !!v.next && v.live && v.visible && v.look === "next"; paused: running && Load.heavy; loops: Animation.Infinite; NumberAnimation { to: 14; duration: 120 } NumberAnimation { to: -12; duration: 200 } NumberAnimation { to: 6; duration: 180 } NumberAnimation { to: 0; duration: 140 } PauseAnimation { duration: 4000 } } } }
        T { x: 92; y: 28; width: 210; maximumLineCount: 1; text: v.next?.text ?? L.t("Попереду вільно"); font { pixelSize: 17; bold: true } }
        T { x: 92; y: 56; width: 210; opacity: 0.65; text: !v.next ? L.t("Додай справу в календарі") : (v.next.day === v.s.agenda.key(v.s.now) ? L.t("Сьогодні") : v.uk.toString(new Date(v.next.day + "T12:00"), "d MMMM")) + (v.next.time ? ", " + v.next.time : "") } }
    WgRing { visible: v.look === "ring"; anchors.fill: parent; inset: 14; thick: 12; tint: v.accent; value: v.today.length ? 1 - v.todo.length / v.today.length : 0
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: -9; text: (v.today.length - v.todo.length) + "/" + v.today.length; font { pixelSize: 32; bold: true } }
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: 20; text: L.t("виконано"); opacity: 0.65 } }
}
