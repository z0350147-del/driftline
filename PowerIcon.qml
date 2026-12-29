import QtQuick
import QtQuick.Shapes

// значки меню живлення; active: кнопка вибрана, тоді значок оживає
Item {
    id: i
    property string name
    property bool active: false
    property color tint: "#ffffff"
    width: 56; height: 56

    component Line: Shape {
        property alias d: svg.path
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: i.tint; strokeWidth: 1.8; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { id: svg }
        }
    }

    Item {
        width: 24; height: 24; scale: i.width / 24; transformOrigin: Item.TopLeft

        // замок: дужка відкривається і клацає назад
        Item {
            visible: i.name === "lock"; width: 24; height: 24
            Line {
                id: shackle
                d: "M8 11 V7.5 A4 4 0 0 1 16 7.5 V11"
                SequentialAnimation on y {
                    running: i.active && i.name === "lock"; loops: Animation.Infinite
                    onStopped: shackle.y = 0
                    NumberAnimation { to: -3; duration: 350; easing.type: Easing.OutCubic }
                    PauseAnimation { duration: 250 }
                    NumberAnimation { to: 0; duration: 220; easing.type: Easing.OutBack; easing.overshoot: 3 }
                    PauseAnimation { duration: 900 }
                }
            }
            Line { d: "M5 11 H19 V21 H5 Z M12 15 V17" }
        }

        // сон: місяць погойдується, спливають літери z
        Item {
            visible: i.name === "moon"; width: 24; height: 24
            Line {
                id: moon
                d: "M19 14 A7.5 7.5 0 1 1 10 5 A6 6 0 0 0 19 14 Z"
                SequentialAnimation on rotation {
                    running: i.active && i.name === "moon"; loops: Animation.Infinite
                    onStopped: moon.rotation = 0
                    NumberAnimation { to: -12; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 8; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            Repeater {
                model: 2
                Text {
                    id: z
                    required property int index
                    property real t: 0
                    visible: i.active
                    x: 15 + t * 4 + index; y: 7 - t * 8
                    text: "z"; color: i.tint; font { pixelSize: 5 + index * 2; bold: true }
                    opacity: Math.sin(Math.PI * t)
                    SequentialAnimation on t {
                        running: i.active && i.name === "moon"
                        PauseAnimation { duration: z.index * 800 }
                        NumberAnimation { from: 0; to: 1; duration: 1600; loops: Animation.Infinite }
                    }
                }
            }
        }

        // перезапуск: стрілка крутиться по колу
        Line {
            id: again
            visible: i.name === "restart"; width: 24; height: 24
            d: "M19 12 A7 7 0 1 1 16.5 6.6 M17 2.5 V7 H12.5"
            SequentialAnimation on rotation {
                running: i.active && i.name === "restart"; loops: Animation.Infinite
                onStopped: again.rotation = 0
                NumberAnimation { from: 0; to: 360; duration: 900; easing.type: Easing.InOutCubic }
                PauseAnimation { duration: 500 }
            }
        }

        // вимкнення: коло дихає, риска пірнає всередину
        Item {
            visible: i.name === "power"; width: 24; height: 24
            Line {
                id: circle
                width: 24; height: 24
                d: "M7 6.5 A8 8 0 1 0 17 6.5"
                SequentialAnimation on scale {
                    running: i.active && i.name === "power"; loops: Animation.Infinite
                    onStopped: circle.scale = 1
                    NumberAnimation { to: 1.1; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutSine }
                }
            }
            Line {
                id: stick
                d: "M12 3 V12"
                SequentialAnimation on y {
                    running: i.active && i.name === "power"; loops: Animation.Infinite
                    onStopped: stick.y = 0
                    NumberAnimation { to: 2; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: -1; duration: 600; easing.type: Easing.InOutSine }
                }
            }
        }
    }
}
