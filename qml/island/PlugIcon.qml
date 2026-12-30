import QtQuick
import qs.qml.core

// вилка з розеткою: сходяться з іскрою і стають значком пристрою або розходяться
Item {
    id: p
    property int mode: 0            // 1 підключено, -1 від'єднано
    property string icon
    property color tint
    property var key                // нова подія: зіграти знову
    property real gap: 0            // 0 разом, 1 нарізно
    property real face: 0           // 0 вилка, 1 значок пристрою
    property real ring: 1
    width: 36; height: 36
    onKeyChanged: if (mode) play()
    function play() { join.stop(); part.stop(); if (mode > 0) join.start(); else part.start() }

    Rectangle {
        anchors.centerIn: parent; width: 8 + 34 * p.ring; height: width; radius: width / 2
        color: "transparent"; border { width: 2.5 * (1 - p.ring) + 0.2; color: p.tint } opacity: 1 - p.ring; visible: p.ring < 1
    }
    Item {
        id: wire
        anchors.fill: parent; opacity: 1 - p.face; scale: 1 - 0.4 * p.face; visible: opacity > 0
        Item {
            x: -7 * p.gap; width: 36; height: 36
            Rectangle { x: 3; y: 17; width: 8; height: 2; radius: 1; color: p.tint }
            Rectangle { x: 10; y: 12; width: 7; height: 12; radius: 3; color: p.tint }
            Rectangle { x: 16; y: 14; width: 5; height: 2; radius: 1; color: p.tint }
            Rectangle { x: 16; y: 20; width: 5; height: 2; radius: 1; color: p.tint }
        }
        Item {
            x: 5 * p.gap; width: 36; height: 36
            Rectangle { x: 18.5; y: 11; width: 7; height: 14; radius: 3; color: "transparent"; border { width: 1.8; color: p.tint } }
            Rectangle { x: 25; y: 17; width: 8; height: 2; radius: 1; color: p.tint }
        }
    }
    Icon { anchors.centerIn: parent; width: 19; height: 19; name: p.icon; tint: p.tint; opacity: p.face; scale: 0.4 + 0.6 * p.face; visible: opacity > 0 }

    SequentialAnimation {
        id: join
        PropertyAction { target: p; property: "face"; value: 0 }
        PropertyAction { target: p; property: "ring"; value: 1 }
        PropertyAction { target: p; property: "gap"; value: 1.6 }
        PauseAnimation { duration: 260 }
        NumberAnimation { target: p; property: "gap"; to: 0; duration: 300; easing.type: Easing.InBack }
        NumberAnimation { target: p; property: "ring"; from: 0; to: 1; duration: 480; easing.type: Easing.OutCubic }
        NumberAnimation { target: p; property: "face"; to: 1; duration: 360; easing.type: Easing.OutBack }
    }
    SequentialAnimation {
        id: part
        PropertyAction { target: p; property: "face"; value: 1 }
        PropertyAction { target: p; property: "ring"; value: 1 }
        PropertyAction { target: p; property: "gap"; value: 0 }
        PauseAnimation { duration: 380 }
        NumberAnimation { target: p; property: "face"; to: 0; duration: 220 }
        NumberAnimation { target: wire; property: "rotation"; to: -10; duration: 80 }
        NumberAnimation { target: wire; property: "rotation"; to: 8; duration: 90 }
        NumberAnimation { target: wire; property: "rotation"; to: 0; duration: 70 }
        NumberAnimation { target: p; property: "gap"; to: 1; duration: 420; easing.type: Easing.OutBack }
    }
}
