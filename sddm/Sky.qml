import QtQuick
import QtQuick.Effects

// перемикач теми: вдень сонце з хмарами, вночі місяць із зорями
Item {
    id: s
    property bool day: false
    property color accent
    signal clicked()
    property real q: day ? 1 : 0
    Behavior on q { NumberAnimation { duration: 720; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
    readonly property real w: Math.max(0, Math.min(1, q))
    width: 104; height: 48; activeFocusOnTab: true
    scale: m.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

    Item {
        id: sky
        anchors.fill: parent; layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software; layer.smooth: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        Rectangle { anchors.fill: parent; radius: 24; gradient: Gradient { GradientStop { position: 0; color: "#0e1230" } GradientStop { position: 1; color: "#2b2f63" } } }
        Rectangle { anchors.fill: parent; radius: 24; opacity: s.w; gradient: Gradient { GradientStop { position: 0; color: "#4aa8f0" } GradientStop { position: 1; color: "#a9dcff" } } }
        Repeater { model: [[14, 12, 3], [28, 30, 2], [40, 14, 2], [52, 33, 3], [20, 37, 2], [60, 10, 2]]
            Rectangle { id: star; required property int index; required property var modelData; x: modelData[0]; y: modelData[1] - 30 * s.q; width: modelData[2]; height: width; radius: width / 2; color: "#ffffff"; opacity: 1 - s.w
                SequentialAnimation on scale { running: !s.day && s.visible; loops: Animation.Infinite; PauseAnimation { duration: 500 + star.index * 370 } NumberAnimation { to: 0.3; duration: 500 } NumberAnimation { to: 1; duration: 500 } PauseAnimation { duration: 1800 } } } }
        // дві гряди хмар: дальня повільніша
        Repeater { model: [[46, 30, 26, 0.5], [64, 22, 30, 0.5], [84, 14, 34, 0.5], [52, 38, 22, 1], [68, 32, 28, 1], [88, 25, 32, 1]]
            Rectangle { required property var modelData; x: modelData[0] + (1 - s.q) * 24 * modelData[3]; y: modelData[1] + (1 - s.q) * 44; width: modelData[2]; height: width; radius: width / 2; color: "#ffffff"; opacity: modelData[3]; visible: sky.layer.enabled } }
    }
    Rectangle { id: cut; anchors.fill: parent; radius: 24; visible: false; layer.enabled: true }
    Item {
        id: orb
        x: 24 + 56 * (1 - s.q); y: 24
        Repeater { model: 8
            Item { required property int index; rotation: index * 45 + 180 * s.q
                Rectangle { x: -1.5; y: -14 - 7 * s.w; width: 3; height: 6; radius: 1.5; color: "#ffd257"; opacity: s.w } } }
        Rectangle { x: -width / 2; y: -width / 2; width: 34 - 8 * s.w; height: width; radius: width / 2; color: Qt.rgba(0.91 + 0.09 * s.w, 0.92 - 0.1 * s.w, 0.97 - 0.63 * s.w, 1)
            Repeater { model: [[8, 9, 8], [19, 17, 6], [12, 22, 4], [20, 7, 4]]
                Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: width; radius: width / 2; color: "#c3c8dd"; opacity: Math.max(0, 1 - 3 * s.w) } } }
    }
    Rectangle { anchors { fill: parent; margins: -4 } radius: 28; color: "transparent"; border { width: 2; color: s.accent } opacity: s.activeFocus ? 1 : m.containsMouse ? 0.6 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.clicked() }
    Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (!e.isAutoRepeat) clicked(); e.accepted = true } }
}
