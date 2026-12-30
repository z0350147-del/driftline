import QtQuick

// цифра годинника, що перекочується при зміні
Item {
    id: d
    property string ch
    property string seen
    property int size: 220
    property int weight: Font.Light
    property real wide: 0.64
    property color color: "#ffffff"
    width: size * wide; height: size * 1.2; clip: true
    Component.onCompleted: seen = ch
    onChChanged: if (seen) roll.restart()
    LockText { id: n; width: d.width; horizontalAlignment: Text.AlignHCenter; text: d.seen; color: d.color; font { pixelSize: d.size; weight: d.weight } }
    SequentialAnimation {
        id: roll
        NumberAnimation { target: n; property: "y"; to: -d.height; duration: 260; easing.type: Easing.InCubic }
        ScriptAction { script: { d.seen = d.ch; n.y = d.height } }
        NumberAnimation { target: n; property: "y"; to: 0; duration: 520; easing.type: Easing.OutBack }
    }
}
