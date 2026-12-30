import QtQuick
import QtQuick.Shapes
import qs.qml.core

// значок із власною анімацією: mute, volume, charge, moon, bolt; решта як Icon
Item {
    id: i
    property string name
    property color tint: "#ffffff"
    property var key            // нова подія: програти анімацію знову
    property bool running: visible
    width: 18; height: 18
    onKeyChanged: play()
    onNameChanged: play()
    onVisibleChanged: if (visible) play()
    function play() {
        if (name === "mute") muted.restart()
        else if (name === "volume") loud.restart()
    }

    Item {
        width: 24; height: 24; scale: i.width / 24; transformOrigin: Item.TopLeft

        // динамік, спільний для mute і volume
        Shape {
            id: speaker
            visible: i.name === "mute" || i.name === "volume"
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: i.tint; strokeWidth: 1.8; fillColor: i.tint; joinStyle: ShapePath.RoundJoin
                PathSvg { path: "M3 9 H7 L12 5 V19 L7 15 H3 Z" } }
        }
        // хвилі вилітають по черзі
        Repeater {
            id: waves
            model: ["M15 9 Q17.5 12 15 15", "M18 6.5 Q22.5 12 18 17.5"]
            Shape {
                required property string modelData
                required property int index
                visible: i.name === "volume"
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: i.tint; strokeWidth: 1.8; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathSvg { path: modelData } }
                SequentialAnimation on opacity {
                    running: i.running && i.name === "volume"; loops: Animation.Infinite
                    PauseAnimation { duration: index * 160 }
                    NumberAnimation { from: 0.2; to: 1; duration: 260 }
                    NumberAnimation { to: 0.2; duration: 420 }
                    PauseAnimation { duration: (1 - index) * 160 }
                }
            }
        }
        // хрестик домальовується двома рисками
        Rectangle { id: cross1; property real k: 1; visible: i.name === "mute"; x: 14.5; y: 11; width: 8 * k; height: 2; radius: 1; color: i.tint; rotation: 45 }
        Rectangle { id: cross2; property real k: 1; visible: i.name === "mute"; x: 14.5; y: 11; width: 8 * k; height: 2; radius: 1; color: i.tint; rotation: -45 }
        SequentialAnimation {
            id: muted
            PropertyAction { targets: [cross1, cross2]; property: "k"; value: 0 }
            NumberAnimation { target: speaker; property: "x"; to: -2; duration: 70 }
            NumberAnimation { target: speaker; property: "x"; to: 2; duration: 90 }
            NumberAnimation { target: speaker; property: "x"; to: 0; duration: 90 }
            NumberAnimation { target: cross1; property: "k"; to: 1; duration: 180; easing.type: Easing.OutBack }
            NumberAnimation { target: cross2; property: "k"; to: 1; duration: 180; easing.type: Easing.OutBack }
        }
        NumberAnimation { id: loud; target: speaker; property: "scale"; from: 0.7; to: 1; duration: 320; easing.type: Easing.OutBack }

        // зарядка: батарея наповнюється, поверх блимає блискавка
        Item {
            visible: i.name === "charge"; width: 24; height: 24
            Rectangle { x: 1; y: 6; width: 20; height: 12; radius: 3; color: "transparent"; border { width: 1.6; color: i.tint } }
            Rectangle { x: 22; y: 10; width: 2; height: 4; radius: 1; color: i.tint }
            Rectangle {
                x: 3.5; y: 8.5; height: 7; radius: 1.5; color: Qt.alpha(i.tint, 0.55)
                NumberAnimation on width { running: i.running && i.name === "charge"; loops: Animation.Infinite; from: 1; to: 15; duration: 1200; easing.type: Easing.InOutSine }
            }
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "transparent"; fillColor: "#ffffff"; PathSvg { path: "M12.5 6 L7.5 13 H11 L10 18 L15 11 H11.5 Z" } }
                SequentialAnimation on opacity {
                    running: i.running && i.name === "charge"; loops: Animation.Infinite
                    NumberAnimation { to: 0.35; duration: 600 }
                    NumberAnimation { to: 1; duration: 600 }
                }
            }
        }

        // місяць гойдається, перегрів пульсує
        Icon {
            x: 2; y: 2; name: i.name; tint: i.tint
            visible: ["mute", "volume", "charge"].indexOf(i.name) < 0
            SequentialAnimation on rotation {
                running: i.running && i.name === "moon"; loops: Animation.Infinite
                NumberAnimation { to: -14; duration: 1400; easing.type: Easing.InOutSine }
                NumberAnimation { to: 8; duration: 1400; easing.type: Easing.InOutSine }
            }
            SequentialAnimation on scale {
                running: i.running && i.name === "bolt"; loops: Animation.Infinite
                NumberAnimation { to: 1.2; duration: 280; easing.type: Easing.OutQuad }
                NumberAnimation { to: 1; duration: 520; easing.type: Easing.InOutSine }
            }
        }
    }
}
