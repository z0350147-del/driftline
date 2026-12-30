import QtQuick

// годинник замка: рядком або стовпчиком
Item {
    id: c
    property string hm: "0000"
    property string look: "thin"
    property color ink: "#ffffff"
    property color a
    property color b
    property bool live: true
    readonly property bool two: look === "stack" || look === "duo"
    readonly property int weight: look === "thin" ? Font.Light : Font.Bold
    readonly property real wide: look === "thin" ? 0.64 : 0.745
    width: two ? 330 : dots.width + 4 * 220 * wide; height: two ? 460 : 264
    // чотири цифри стоять на своїх місцях, тому зміна вигляду їх не перестворює
    Repeater {
        model: 4
        LockDigit {
            required property int index
            readonly property bool low: index > 1
            ch: c.hm.charAt(index); weight: c.look === "duo" && low ? Font.Light : c.weight; wide: c.wide
            color: c.look === "duo" && !low ? c.a : c.ink
            x: (c.two ? (c.width - 2 * width) / 2 + (index % 2) * width : index * width + (low ? dots.width : 0))
            y: c.two ? (low ? 200 : -4) : 0
        }
    }
    Item {
        id: dots
        visible: !c.two; x: 2 * 220 * c.wide; width: 70; height: 264
        Repeater {
            model: 2
            Rectangle {
                required property int index
                x: 25; y: 100 + index * 70; width: 20; height: 20; radius: 10
                color: index ? c.b : c.a
                SequentialAnimation on opacity {
                    running: c.live && c.visible && !c.two; loops: Animation.Infinite
                    NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                }
            }
        }
    }
}
