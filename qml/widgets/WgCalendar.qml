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
    readonly property date first: new Date(s.now.getFullYear(), s.now.getMonth(), 1)
    readonly property int offset: (first.getDay() + 6) % 7
    readonly property int days: new Date(s.now.getFullYear(), s.now.getMonth() + 1, 0).getDate()
    Item {
        visible: v.look === "month"; anchors.fill: parent
        T { x: 22; y: 14; text: v.cap(v.uk.standaloneMonthName(v.s.now.getMonth())) + " " + v.s.now.getFullYear(); font { pixelSize: 17; bold: true } }
        Row { x: 17; y: 42; Repeater { model: [L.t("Пн"), L.t("Вт"), L.t("Ср"), L.t("Чт"), L.t("Пт"), L.t("Сб"), L.t("Нд")]; T { required property string modelData; width: 35; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 11; opacity: 0.5 } } }
        Grid { x: 17; y: 62; columns: 7
            Repeater { model: 42; Item {
                id: c
                required property int index
                readonly property int day: index - v.offset + 1
                readonly property bool real_: day > 0 && day <= v.days
                readonly property bool today: day === v.s.now.getDate()
                width: 35; height: 34
                Rectangle { anchors.centerIn: parent; width: 32; height: 32; radius: 16; color: v.accent; visible: c.today
                    SequentialAnimation on scale { running: c.today && v.live && v.visible; paused: running && Load.heavy; loops: Animation.Infinite
                        NumberAnimation { to: 1.1; duration: 800; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutSine } PauseAnimation { duration: 1400 } } }
                T { anchors.centerIn: parent; text: c.real_ ? c.day : ""; color: c.today ? Theme.bg : c.index % 7 > 4 ? v.accent : Theme.text; font.bold: c.today }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 28; width: 4; height: 4; radius: 2; color: c.today ? Theme.bg : v.accent
                    visible: c.real_ && v.s.agenda.items.some(i => !i.done && i.day === v.s.agenda.key(new Date(v.s.now.getFullYear(), v.s.now.getMonth(), c.day))) }
            } } }
    }
    Item {
        visible: v.look === "day"; anchors.fill: parent
        Rectangle { width: parent.width; height: 48; color: v.accent; topLeftRadius: 24; topRightRadius: 24
            T { anchors.centerIn: parent; text: v.cap(v.uk.toString(v.s.now, "dddd")); color: Theme.bg; font { pixelSize: 17; bold: true } } }
        WgRoll { anchors.horizontalCenter: parent.horizontalCenter; y: 50; text: String(v.s.now.getDate()); size: 88 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 172; text: v.uk.toString(v.s.now, "MMMM yyyy"); opacity: 0.65; font.pixelSize: 14 }
    }
    Row {
        visible: v.look === "week"; anchors.centerIn: parent; spacing: 6
        Repeater { model: 7
            Rectangle {
                id: wd
                required property int index
                readonly property date day: new Date(v.s.now.getFullYear(), v.s.now.getMonth(), v.s.now.getDate() - (v.s.now.getDay() + 6) % 7 + index)
                readonly property bool today: day.toDateString() === v.s.now.toDateString()
                width: 46; height: today ? 92 : 78; radius: 23; color: today ? v.accent : Theme.fade(0.08); anchors.verticalCenter: parent.verticalCenter
                transform: Appear { delay: wd.index * 60 }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: wd.today ? 18 : 14; text: v.uk.toString(wd.day, "ddd"); color: wd.today ? Theme.bg : Theme.text; opacity: wd.today ? 1 : 0.6; font.pixelSize: 12 }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: wd.today ? 44 : 38; text: wd.day.getDate(); color: wd.today ? Theme.bg : wd.index > 4 ? v.accent : Theme.text; font { pixelSize: 19; bold: true } }
            } }
    }
}
