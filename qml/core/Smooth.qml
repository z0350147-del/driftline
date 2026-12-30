import QtQuick

T {
    id: st
    property string value
    property string seen
    property real dim: 1
    property real k: 1
    text: seen
    opacity: dim * k
    transform: Translate { y: (1 - st.k) * 6 }
    Component.onCompleted: seen = value
    onValueChanged: {
        if (visible && seen !== "") swap.restart()
        else { swap.stop(); k = 1; seen = value }
    }
    SequentialAnimation {
        id: swap
        NumberAnimation { target: st; property: "k"; to: 0; duration: 130; easing.type: Easing.InCubic }
        ScriptAction { script: st.seen = st.value }
        NumberAnimation { target: st; property: "k"; to: 1; duration: 240; easing.type: Easing.OutCubic }
    }
}
