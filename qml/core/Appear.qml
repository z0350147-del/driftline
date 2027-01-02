import QtQuick

// поява зі стрибком. Ставиться в transform, тому не ламає scale і opacity елемента
Translate {
    id: t
    property int delay: 0
    property real from: 24
    property bool side: false
    property var key: true
    property var anim: SequentialAnimation {
        PropertyAction { target: t; property: t.side ? "x" : "y"; value: Load.low ? t.from * 0.4 : t.from }
        PauseAnimation { duration: Math.max(0, t.delay * Load.k) }
        NumberAnimation { target: t; property: t.side ? "x" : "y"; to: 0; duration: 460 * Load.k; easing.type: Load.back; easing.overshoot: 1.6 }
    }
    onKeyChanged: if (key !== false) anim.restart()
    Component.onCompleted: anim.restart()
}
