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
    readonly property string hm: Qt.formatTime(s.now, "HH:mm")
    readonly property string day: cap(uk.toString(s.now, "dddd, d MMMM"))
    property int sec: 0
    // тримаємось початку секунди, тому жодної не пропускаємо
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: v.live && v.visible && v.look === "ring"; onTriggered: { const n = new Date(); v.sec = n.getSeconds(); interval = 1010 - n.getMilliseconds() } }
    // плакат: день на всю ширину, під ним час у плашці й дата
    Item {
        visible: v.look === "poster"; anchors.fill: parent
        T { x: 10; width: parent.width - 20; height: 168; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: v.uk.toString(v.s.now, "dddd").toUpperCase()
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 40; font { family: Theme.display; pixelSize: 148; weight: 800; letterSpacing: 2 } }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 184; spacing: 22
            Rectangle { width: big.width + 48; height: 64; radius: 32; color: v.accent
                WgRoll { id: big; anchors.centerIn: parent; text: v.hm; size: 34; weight: 700; family: Theme.display; color: Theme.bg } }
            T { anchors.verticalCenter: parent.verticalCenter; text: v.uk.toString(v.s.now, "d MMMM"); font { family: Theme.display; pixelSize: 34; weight: 400 } }
        }
    }
    // час на всю ширину: години світлі, хвилини кольорові
    Item {
        visible: v.look === "big"; anchors.fill: parent
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: -8; spacing: 8
            WgRoll { text: v.hm.slice(0, 2); size: 256; weight: 800; family: Theme.display }
            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 52; Repeater { model: 2; Rectangle { width: 36; height: 36; radius: 18; color: v.accent } } }
            WgRoll { text: v.hm.slice(3); size: 256; weight: 800; family: Theme.display; color: v.accent }
        }
        T { y: 316; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: v.day; font { family: Theme.display; pixelSize: 34; weight: 400 } }
    }
    // те саме, що «Великий день», але стовпчиком і притиснуте до лівого краю
    Item {
        visible: v.look === "left"; anchors { fill: parent; leftMargin: v.d?.bare === true ? 0 : 48; rightMargin: v.d?.bare === true ? 0 : 32 }
        Rectangle { y: 8; width: big3.width + 44; height: 58; radius: 29; color: v.accent
            WgRoll { id: big3; anchors.centerIn: parent; text: v.hm; size: 30; weight: 700; family: Theme.display; color: Theme.bg } }
        T { y: 78; width: parent.width; height: 132; verticalAlignment: Text.AlignVCenter; text: v.cap(v.uk.toString(v.s.now, "dddd")); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 40; font { family: Theme.display; pixelSize: 104; weight: 800 } }
        T { y: 218; width: parent.width; text: v.uk.toString(v.s.now, "d MMMM"); color: v.accent; font { family: Theme.display; pixelSize: 58; weight: 300 } }
    }
    WgChip {
        visible: v.look === "chip"; title: v.hm; sub: v.cap(v.uk.toString(v.s.now, "dddd, MMMM"))
        Rectangle { anchors.fill: parent; radius: 17; color: v.accent; T { anchors.centerIn: parent; text: v.s.now.getDate(); color: Theme.bg; font { family: Theme.display; pixelSize: 21; weight: 700 } } }
    }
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
        T { width: parent.width; text: v.cap(L.words._h?.[v.s.now.getHours()] ?? ""); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; font { pixelSize: 38; bold: true } }
        T {
            id: mw
            width: parent.width; text: L.words._m?.[v.s.now.getMinutes()] ?? ""; color: v.accent; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; font { pixelSize: 34; bold: true }
            transform: Translate { id: mt }
            onTextChanged: mi.restart()
            ParallelAnimation { id: mi
                NumberAnimation { target: mt; property: "x"; from: 40; to: 0; duration: 500; easing.type: Load.back }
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
                    Behavior on height { NumberAnimation { duration: 300 * Load.k; easing.type: Load.back } } Behavior on color { ColorAnimation { duration: 300 * Load.k } } }
            }
        }
        WgRoll { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; text: v.hm; size: 46 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 134; text: v.uk.toString(v.s.now, "ddd, d MMM"); opacity: 0.65 }
    }
}
