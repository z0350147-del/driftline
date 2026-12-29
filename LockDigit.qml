import QtQuick

// цифра годинника, що перекочується при зміні
Item {
    id: d
    property string ch
    property string seen
    property int size: 220
    width: size * 0.64; height: size * 1.2; clip: true
    Component.onCompleted: seen = ch
    onChChanged: if (seen) roll.restart()
    LockText { id: n; width: d.width; horizontalAlignment: Text.AlignHCenter; text: d.seen; font { pixelSize: d.size; weight: Font.Light } }
    SequentialAnimation {
        id: roll
        NumberAnimation { target: n; property: "y"; to: -d.height; duration: 260; easing.type: Easing.InCubic }
        ScriptAction { script: { d.seen = d.ch; n.y = d.height } }
        NumberAnimation { target: n; property: "y"; to: 0; duration: 520; easing.type: Easing.OutBack }
    }
}
