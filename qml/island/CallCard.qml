import QtQuick
import qs.qml.core

// дзвінок на острові: від фото розходяться хвилі, по острову ходить світло, слухавка підстрибує
Item {
    id: k
    property var cfg
    property var ring: null         // поки гасне, лишається останній
    property bool on: false
    property var it: null
    onRingChanged: if (ring) it = ring
    readonly property color go: "#30d158"
    readonly property color stop: "#ff453a"
    readonly property string who: it?.who ?? ""
    readonly property bool named: who !== "" && (who[0].toLowerCase() !== who[0].toUpperCase() || /[0-9]/.test(who[0]))
    opacity: on ? 1 : 0; visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
    onOnChanged: if (on) { enter.restart(); beat.restart() }

    // світло від фото до кнопок, у такт хвилям
    Rectangle {
        id: glow
        property real p: 0
        x: -16; y: -2; width: k.width + 32; height: k.height + 4; radius: height / 2; opacity: 0.26 * (1 - p)
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: k.go } GradientStop { position: Math.min(0.98, 0.15 + glow.p * 0.8); color: Qt.alpha(k.go, 0.5) } GradientStop { position: 1; color: "transparent" } }
    }
    SequentialAnimation {
        id: beat
        running: k.on && k.visible; loops: Animation.Infinite
        NumberAnimation { target: glow; property: "p"; from: 0; to: 1; duration: 1500; easing.type: Easing.OutSine }
        PauseAnimation { duration: 250 }
    }

    Item {
        id: face
        x: 2; width: 46; height: 46; anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: 3
            Rectangle {
                id: wave
                required property int index
                property real p: 0
                // справжній розмір, а не scale: коло лишається рівним
                width: 46 + 44 * p; height: width; radius: width / 2; anchors.centerIn: parent
                color: "transparent"; border { width: 2; color: k.go } opacity: 0.55 * (1 - p)
                SequentialAnimation on p {
                    running: k.on && k.visible; loops: Animation.Infinite
                    PauseAnimation { duration: wave.index * 500 }
                    NumberAnimation { from: 0; to: 1; duration: 1500; easing.type: Easing.OutCubic }
                    PauseAnimation { duration: (2 - wave.index) * 500 }
                }
            }
        }
        Rectangle { anchors.fill: parent; radius: 23; color: Qt.tint("#101312", Qt.alpha(k.go, 0.42))
            T { visible: k.named; anchors.centerIn: parent; text: k.who.charAt(0).toUpperCase(); color: "#ffffff"; font { pixelSize: 21; bold: true } }
            Icon { visible: !k.named; anchors.centerIn: parent; width: 21; height: 21; name: "call"; tint: "#ffffff" } }
    }
    Column {
        id: words
        x: 64; width: k.width - 64 - btns.width - 14; anchors.verticalCenter: parent.verticalCenter; spacing: 1
        transform: Translate { id: slide }
        T { width: parent.width; text: k.who; font { pixelSize: 17; bold: true } }
        Row {
            spacing: 5
            T { id: app; text: (k.it?.app ? k.it.app + "  ·  " : "") + L.t("Дзвонить"); font.pixelSize: 12; opacity: 0.7 }
            Row { spacing: 3; y: 8
                Repeater { model: 3
                    Rectangle {
                        id: dot
                        required property int index
                        width: 3; height: 3; radius: 1.5; color: Theme.text; opacity: 0.25
                        SequentialAnimation on opacity { running: k.on && k.visible; loops: Animation.Infinite
                            PauseAnimation { duration: dot.index * 180 } NumberAnimation { to: 0.9; duration: 200 } NumberAnimation { to: 0.25; duration: 320 } PauseAnimation { duration: 720 - dot.index * 180 } }
                    } } }
        }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; enabled: k.on; onClicked: Calls.show() }
    Row {
        id: btns
        anchors { right: parent.right; rightMargin: -2; verticalCenter: parent.verticalCenter } spacing: 10
        Repeater {
            model: !k.it ? [] : [[k.it.no ?? k.it.hush, k.stop, k.it.no ? "x" : "mute"], [k.it.yes, k.go, "call"]].filter(b => b[0])
            Item {
                id: b
                required property var modelData
                required property int index
                readonly property bool take: modelData[2] === "call"
                width: 44; height: 44
                property real k2: 0
                scale: (bm.pressed ? 0.86 : bm.containsMouse ? 1.08 : 1) * k2
                Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } }
                Timer { running: true; interval: 160 + b.index * 90; onTriggered: b.k2 = 1 }
                Rectangle { anchors.fill: parent; radius: 22; color: b.modelData[1]; opacity: bm.containsMouse ? 1 : 0.88 }
                Icon {
                    id: gl
                    anchors.centerIn: parent; width: 20; height: 20; name: b.modelData[2]; tint: "#ffffff"
                    transform: Translate { id: hop }
                    SequentialAnimation {
                        running: b.take && k.on && k.visible; loops: Animation.Infinite; onStopped: { gl.rotation = 0; hop.y = 0 }
                        NumberAnimation { target: hop; property: "y"; to: -4; duration: 140; easing.type: Easing.OutQuad }
                        NumberAnimation { target: gl; property: "rotation"; to: -18; duration: 70 } NumberAnimation { target: gl; property: "rotation"; to: 16; duration: 90 } NumberAnimation { target: gl; property: "rotation"; to: -12; duration: 90 } NumberAnimation { target: gl; property: "rotation"; to: 0; duration: 80 }
                        NumberAnimation { target: hop; property: "y"; to: 0; duration: 320; easing.type: Easing.OutBounce }
                        PauseAnimation { duration: 860 }
                    }
                }
                MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Calls.press(b.modelData[0]) }
            }
        }
    }
    ParallelAnimation {
        id: enter
        NumberAnimation { target: face; property: "scale"; from: 0.3; to: 1; duration: 560; easing.type: Load.back; easing.overshoot: 2 }
        NumberAnimation { target: slide; property: "x"; from: 34; to: 0; duration: 460; easing.type: Easing.OutCubic }
        NumberAnimation { target: words; property: "opacity"; from: 0; to: 1; duration: 320 }
    }
}
