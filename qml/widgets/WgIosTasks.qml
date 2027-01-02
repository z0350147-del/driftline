import QtQuick
import qs.qml.core

// нагадування: те саме, що справи в календарі острова
Ios {
    id: v
    readonly property var today: s.agenda.items && s.agenda.on(s.now)
    readonly property var todo: today.filter(i => !i.done)
    readonly property bool wide: look === "medium"
    component Line: Item {
        id: l
        property var o
        height: 27
        Rectangle { y: 5; width: 16; height: 16; radius: 8; color: l.o.done ? v.tone("orange") : "transparent"; border { width: 1.5; color: l.o.done ? v.tone("orange") : v.soft(0.35) } Behavior on color { ColorAnimation { duration: 200 * Load.k } } }
        T { x: 24; width: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; maximumLineCount: 1; color: v.soft(l.o.done ? 0.45 : 1); text: (v.wide && l.o.time ? l.o.time + "  " : "") + l.o.text; font { pixelSize: 13; strikeout: l.o.done } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: v.s.agenda.toggle(l.o.id) } }
    Item { anchors.fill: parent; anchors.margins: 18
        Rectangle { width: 30; height: 30; radius: 15; color: v.glass ? "#40ffffff" : v.tone("orange"); Icon { anchors.centerIn: parent; width: 17; height: 17; name: "todo"; tint: v.real || v.glass ? "#ffffff" : Theme.bg } }
        T { x: v.wide ? 0 : 60; y: v.wide ? 66 : -7; width: v.wide ? 110 : parent.width - 60; horizontalAlignment: v.wide ? Text.AlignLeft : Text.AlignRight; color: v.ink; text: v.todo.length; font { pixelSize: 32; weight: 700 } }
        T { y: v.wide ? 110 : 36; width: v.wide ? 110 : parent.width; color: v.tone("orange"); text: L.t("Сьогодні"); font { pixelSize: 14; weight: 700 } }
        T { visible: !v.today.length; x: v.wide ? 126 : 0; y: v.wide ? 0 : 60; width: v.wide ? 198 : parent.width; height: v.wide ? parent.height : 70; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; color: v.soft(0.5); text: L.t("Справ немає, відпочивай"); font.pixelSize: 13 }
        Column { x: v.wide ? 126 : 0; y: v.wide ? 0 : 57; width: v.wide ? 198 : parent.width; Repeater { model: (v.wide ? v.today : v.todo).slice(0, v.wide ? 5 : 3); Line { required property var modelData; o: modelData; width: parent.width } } } }
}
