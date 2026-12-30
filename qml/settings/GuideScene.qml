import QtQuick
import Quickshell.Widgets
import qs.qml.core

// маленький живий стіл, що показує, про що розділ
ClippingRectangle {
    id: g
    property var cfg
    property string kind: "start"
    property int step: 0            // 0..3 по колу
    radius: 24; color: "#141019"
    onKindChanged: { step = 0; beat.restart() }
    Timer { id: beat; interval: 1300; repeat: true; running: g.visible; onTriggered: g.step = (g.step + 1) % 4 }
    readonly property color hue: cfg.color1

    component Win: Rectangle {
        property bool on: false
        property color tone: "#2a2733"
        radius: 10; color: tone; border { width: 2; color: on ? g.hue : "#22ffffff" }
        Behavior on x { NumberAnimation { duration: 480; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        Behavior on y { NumberAnimation { duration: 480; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        Behavior on width { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
        Row { x: 9; y: 9; spacing: 4; Repeater { model: 3; Rectangle { width: 5; height: 5; radius: 2.5; color: "#55ffffff" } } }
        Rectangle { x: 10; y: 24; width: Math.max(0, parent.width - 40); height: 5; radius: 2.5; color: "#26ffffff" }
        Rectangle { x: 10; y: 36; width: Math.max(0, parent.width - 70); height: 5; radius: 2.5; color: "#1affffff" }
    }

    Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; source: Thumbs.url(g.cfg.wallpaper); opacity: 0.5 }
    Item {
        id: desk
        anchors.centerIn: parent; width: 460; height: parent.height

        // острів угорі
        Rectangle {
            id: isl
            z: 4
            readonly property bool big: g.kind === "island" && g.step % 2 === 1
            readonly property bool loud: g.kind === "sound"
            anchors.horizontalCenter: parent.horizontalCenter; y: 8; color: "#000000"
            width: big ? 230 : loud ? 170 : 104; height: big ? 92 : 24; radius: big ? 22 : 12
            Behavior on width { NumberAnimation { duration: 460; easing.type: Easing.OutBack } }
            Behavior on height { NumberAnimation { duration: 460; easing.type: Easing.OutBack } }
            Text { x: isl.loud ? 12 : (parent.width - width) / 2; y: 5; text: "12:45"; color: "#ffffff"; font { pixelSize: 11; bold: true } }
            Rectangle { visible: isl.loud; x: 56; y: 9; width: 100; height: 6; radius: 3; color: "#33ffffff"
                Rectangle { width: [30, 55, 90, 60][g.step]; height: 6; radius: 3; color: g.hue; Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } } } }
            Row { anchors.horizontalCenter: parent.horizontalCenter; y: 34; spacing: 8; opacity: isl.big ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 240 } }
                Repeater { model: 4; Rectangle { required property int index; width: 44; height: 44; radius: 14; color: index === 0 ? g.hue : "#2c2c2e" } } }
        }

        // перші кроки: пошук, програма, закрити
        Item {
            anchors.fill: parent; visible: g.kind === "start"
            Win { x: 110; y: 42; width: 240; height: 104; on: true; opacity: g.step === 2 ? 1 : 0; scale: g.step === 2 ? 1 : 0.7 }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter; y: 58; width: 230; height: 74; radius: 18; color: "#000000"
                opacity: g.step === 1 ? 1 : 0; scale: g.step === 1 ? 1 : 0.8
                Behavior on opacity { NumberAnimation { duration: 240 } } Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack } }
                Text { x: 16; y: 10; text: "fire▏"; color: "#ffffff"; font { pixelSize: 13; bold: true } }
                Rectangle { x: 8; y: 36; width: 214; height: 30; radius: 11; color: g.hue; Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "Firefox"; color: Theme.bg; font { pixelSize: 12; bold: true } } }
            }
        }
        // док
        Rectangle {
            visible: g.kind === "island" || g.kind === "start"; anchors.horizontalCenter: parent.horizontalCenter
            y: g.kind === "island" && g.step >= 2 ? desk.height - 40 : desk.height + 4; width: 176; height: 32; radius: 13; color: "#cc000000"
            Behavior on y { NumberAnimation { duration: 460; easing.type: Easing.OutBack } }
            Row { anchors.centerIn: parent; spacing: 9; Repeater { model: 6; Rectangle { required property int index; width: 18; height: 18; radius: 6; color: index === 2 ? g.hue : "#55ffffff" } } }
        }
        // вікна: одне, два поруч, фокус, вільне
        Item {
            anchors.fill: parent; visible: g.kind === "windows"
            Win { x: 40; y: 42; width: g.step === 0 ? 380 : 186; height: 106; on: g.step !== 2 }
            Win { tone: "#332c3f"; x: g.step === 3 ? 200 : 234; y: g.step === 3 ? 60 : 42; width: g.step === 3 ? 150 : 186; height: g.step === 3 ? 76 : 106; opacity: g.step === 0 ? 0 : 1; scale: g.step === 0 ? 0.7 : 1; on: g.step >= 2 }
        }
        // столи
        Item {
            anchors.fill: parent; visible: g.kind === "spaces"
            readonly property int at: [0, 1, 2, 1][g.step]
            Row {
                y: 46; spacing: 30; x: 125 - parent.at * 240; Behavior on x { NumberAnimation { duration: 620; easing.type: Easing.OutCubic } }
                Repeater { model: 3
                    Rectangle { required property int index; width: 210; height: 82; radius: 14; color: "#66000000"; border { width: 2; color: g.step === index ? g.hue : "#22ffffff" }
                        Win { x: 10; y: 10; width: parent.index === 1 ? 92 : 190; height: 62 }
                        Win { visible: parent.index === 1; x: 108; y: 10; width: 92; height: 62 }
                    } }
            }
            Row { anchors.horizontalCenter: parent.horizontalCenter; y: 138; spacing: 6; Repeater { model: 3; Rectangle { required property int index; width: parent.parent.at === index ? 22 : 8; height: 8; radius: 4; color: parent.parent.at === index ? g.hue : "#55ffffff"; Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutBack } } } } }
        }
        // знімок
        Item {
            anchors.fill: parent; visible: g.kind === "shots"
            Win { x: 90; y: 42; width: 280; height: 106 }
            Rectangle { x: 130; y: 56; width: g.step === 0 ? 0 : 180; height: g.step === 0 ? 0 : 74; color: g.step === 2 ? "#ffffff" : "#22ffffff"; border { width: 2; color: g.hue }
                Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } } Behavior on height { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } } Behavior on color { ColorAnimation { duration: 260 } } }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: g.step === 3 ? 126 : 170; width: 130; height: 26; radius: 13; color: "#000000"; Behavior on y { NumberAnimation { duration: 420; easing.type: Easing.OutBack } } Text { anchors.centerIn: parent; text: L.t("Скопійовано ✓"); color: "#ffffff"; font { pixelSize: 11; bold: true } } }
        }
        // віджети
        Item {
            anchors.fill: parent; visible: g.kind === "widgets"
            Rectangle { x: 70; y: 48; width: 90; height: 64; radius: 16; color: "#cc000000"; Text { anchors.centerIn: parent; text: "12:45"; color: g.hue; font { pixelSize: 20; bold: true } } }
            Rectangle { visible: g.step === 2; x: 60; y: 48; width: 330; height: 1; color: g.hue }
            Rectangle {
                id: ball
                x: [280, 200, 174, 174][g.step]; y: [118, 92, 48, 48][g.step]; width: g.step === 3 ? 128 : 64; height: 64; radius: g.step === 3 ? 16 : 32; color: "#cc000000"; border { width: 2; color: g.hue }
                Behavior on x { NumberAnimation { duration: 620; easing.type: Easing.InOutCubic } } Behavior on y { NumberAnimation { duration: 620; easing.type: Easing.InOutCubic } }
                Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.OutBack } } Behavior on radius { NumberAnimation { duration: 420 } }
                Text { anchors.centerIn: parent; text: "42%"; color: "#ffffff"; font { pixelSize: 15; bold: true } }
            }
            Icon { x: ball.x + ball.width - 14; y: ball.y + 44; width: 20; height: 20; name: "cursor"; tint: "#ffffff" }
        }
        // нове: питання, думає, відповідь друкується
        Item {
            anchors.fill: parent; visible: g.kind === "fresh"
            Rectangle {
                x: 270; y: 46; width: 130; height: 26; radius: 13; color: g.hue; opacity: g.step === 0 ? 0 : 1; scale: g.step === 0 ? 0.7 : 1; transformOrigin: Item.Right
                Behavior on opacity { NumberAnimation { duration: 220 } } Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack } }
                Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 102; height: 5; radius: 2.5; color: Theme.bg; opacity: 0.7 }
            }
            Rectangle {
                x: 60; y: 82; width: 250; height: 66; radius: 18; color: "#cc000000"; opacity: g.step >= 1 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 } }
                Icon { x: 14; y: 14; width: 18; height: 18; name: "spark"; tint: g.hue; rotation: g.step * 90; Behavior on rotation { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } } }
                Repeater { model: [180, 150, 96]; Rectangle { required property int modelData; required property int index; x: 44; y: 16 + index * 14; height: 5; radius: 2.5; color: "#aaffffff"
                    width: g.step >= 2 ? modelData : 0; Behavior on width { SequentialAnimation { PauseAnimation { duration: g.step >= 2 ? index * 260 : 0 } NumberAnimation { duration: 380; easing.type: Easing.OutCubic } } } } }
            }
        }
        // музика
        Row {
            visible: g.kind === "sound"; anchors.horizontalCenter: parent.horizontalCenter; y: 58; spacing: 7
            Repeater { model: 22; Rectangle { required property int index; anchors.verticalCenter: parent.verticalCenter; width: 7; radius: 3.5; color: g.hue; opacity: 0.85
                height: 12 + 60 * Math.abs(Math.sin(index * 0.7 + g.step * 1.9)) * [0.45, 0.7, 1, 0.75][g.step]; Behavior on height { NumberAnimation { duration: 520; easing.type: Easing.InOutSine } } } }
        }
    }
}
