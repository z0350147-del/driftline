import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes

Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: Qt.locale("uk_UA")
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property string hm: Qt.formatTime(s.now, "HH:mm")
    readonly property string day: cap(uk.toString(s.now, "dddd, d MMMM"))
    property int sec: 0
    // тримаємось початку секунди, тому жодної не пропускаємо
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: v.live && v.visible && v.look === "ring"; onTriggered: { const n = new Date(); v.sec = n.getSeconds(); interval = 1010 - n.getMilliseconds() } }
    Column {
        visible: v.look === "digits"; anchors.centerIn: parent; spacing: 0
        WgRoll { anchors.horizontalCenter: parent.horizontalCenter; text: v.hm; size: 92; color: v.accent }
        T { anchors.horizontalCenter: parent.horizontalCenter; text: v.day; font.pixelSize: 17 }
    }
    Item {
        visible: v.look === "stack"; anchors.fill: parent
        WgRoll { anchors.horizontalCenter: parent.horizontalCenter; y: 0; text: v.hm.slice(0, 2); size: 104 }
        WgRoll { anchors.horizontalCenter: parent.horizontalCenter; y: 94; text: v.hm.slice(3); size: 104; color: v.accent }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 232; text: v.cap(v.uk.toString(v.s.now, "ddd, d MMM")); font.pixelSize: 15; opacity: 0.75 }
    }
    Row {
        visible: v.look === "flip"; anchors.centerIn: parent; spacing: 8
        Repeater {
            model: 4
            Item {
                id: card
                required property int index
                readonly property string ch: v.hm.charAt(index < 2 ? index : index + 1)
                property string seen: ""
                Component.onCompleted: seen = ch
                onChChanged: if (seen) turn.restart()
                width: 68 + (index === 1 ? 10 : 0); height: 116
                Rectangle {
                    width: 68; height: 116; radius: 16; color: Theme.fade(0.1)
                    transform: Scale { id: sq; origin.y: 58 }
                    T { anchors.centerIn: parent; text: card.seen; color: card.index < 2 ? Theme.text : v.accent; font { pixelSize: 80; bold: true } }
                    Rectangle { y: 57; width: parent.width; height: 2; color: Qt.alpha(Theme.bg, 0.7) }
                }
                SequentialAnimation {
                    id: turn
                    NumberAnimation { target: sq; property: "yScale"; to: 0; duration: 180; easing.type: Easing.InQuad }
                    ScriptAction { script: card.seen = card.ch }
                    NumberAnimation { target: sq; property: "yScale"; to: 1; duration: 420; easing.type: Easing.OutBounce }
                }
            }
        }
    }
    Column {
        visible: v.look === "words"; anchors.centerIn: parent; width: parent.width - 48; spacing: 2
        readonly property var hours: ["нульова", "перша", "друга", "третя", "четверта", "п’ята", "шоста", "сьома", "восьма", "дев’ята", "десята", "одинадцята", "дванадцята", "тринадцята", "чотирнадцята", "п’ятнадцята", "шістнадцята", "сімнадцята", "вісімнадцята", "дев’ятнадцята", "двадцята", "двадцять перша", "двадцять друга", "двадцять третя"]
        readonly property var ones: ["нуль", "одна", "дві", "три", "чотири", "п’ять", "шість", "сім", "вісім", "дев’ять", "десять", "одинадцять", "дванадцять", "тринадцять", "чотирнадцять", "п’ятнадцять", "шістнадцять", "сімнадцять", "вісімнадцять", "дев’ятнадцять"]
        function minutes(m) { return m === 0 ? "рівно" : m < 10 ? "нуль " + ones[m] : m < 20 ? ones[m] : ["двадцять", "тридцять", "сорок", "п’ятдесят"][Math.floor(m / 10) - 2] + (m % 10 ? " " + ones[m % 10] : "") }
        T { width: parent.width; text: v.cap(parent.hours[v.s.now.getHours()]); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; font { pixelSize: 38; bold: true } }
        T {
            id: mw
            width: parent.width; text: parent.minutes(v.s.now.getMinutes()); color: v.accent; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; font { pixelSize: 34; bold: true }
            transform: Translate { id: mt }
            onTextChanged: mi.restart()
            ParallelAnimation { id: mi
                NumberAnimation { target: mt; property: "x"; from: 40; to: 0; duration: 500; easing.type: Easing.OutBack }
                NumberAnimation { target: mw; property: "opacity"; from: 0; to: 1; duration: 350 } }
        }
        T { topPadding: 6; width: parent.width; text: v.day; opacity: 0.65; font.pixelSize: 14 }
    }
    Item {
        visible: v.look === "ring"; anchors.fill: parent
        Repeater {
            model: 60
            Item {
                id: tk
                required property int index
                readonly property bool on: index <= v.sec
                anchors.centerIn: parent; rotation: index * 6
                Rectangle { x: -2; y: -98; width: 4; height: tk.index === v.sec ? 18 : 10; radius: 2; color: tk.on ? v.accent : Theme.fade(0.15)
                    Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutBack } } Behavior on color { ColorAnimation { duration: 300 } } }
            }
        }
        WgRoll { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; text: v.hm; size: 46 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 134; text: v.uk.toString(v.s.now, "ddd, d MMM"); opacity: 0.65 }
    }
}
