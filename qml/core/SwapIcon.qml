import QtQuick

Icon {
    id: si
    property string want
    property string seen
    name: seen
    Component.onCompleted: seen = want
    onWantChanged: {
        if (visible && seen !== "") flip.restart()
        else { flip.stop(); scale = 1; seen = want }
    }
    SequentialAnimation {
        id: flip
        NumberAnimation { target: si; property: "scale"; to: 0; duration: 110; easing.type: Easing.InCubic }
        ScriptAction { script: si.seen = si.want }
        NumberAnimation { target: si; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack }
    }
}
