import QtQuick

// підпис, що від'їжджає вбік, а новий приїжджає з іншого боку
Item {
    id: sw
    property string value
    property int dir: 1
    property color color: "#ffffff"
    property int size: 13
    property bool bold: false
    property string seen
    property real slide: 0
    height: size + 6
    clip: true
    Component.onCompleted: seen = value
    onValueChanged: if (visible && seen !== "" && value !== "") go.restart(); else { go.stop(); slide = 0; t.opacity = 1; seen = value }
    Text { id: t; x: (sw.width - width) / 2 + sw.slide; text: sw.seen; color: sw.color; textFormat: Text.PlainText; font { pixelSize: sw.size; bold: sw.bold } }
    SequentialAnimation {
        id: go
        ParallelAnimation {
            NumberAnimation { target: sw; property: "slide"; to: -34 * sw.dir; duration: 120; easing.type: Easing.InCubic }
            NumberAnimation { target: t; property: "opacity"; to: 0; duration: 120 }
        }
        ScriptAction { script: { sw.seen = sw.value; sw.slide = 34 * sw.dir } }
        ParallelAnimation {
            NumberAnimation { target: sw; property: "slide"; to: 0; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
            NumberAnimation { target: t; property: "opacity"; to: 1; duration: 200 }
        }
    }
}
