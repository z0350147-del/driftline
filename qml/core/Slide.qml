import QtQuick

// повзунок: заливка плавно доганяє палець, кулька виростає під курсором
Item {
    id: s
    property var cfg
    property real value: 0
    property bool active: true
    readonly property real v: Math.max(0, Math.min(1, value))
    readonly property bool held: area.pressed || rest.running
    property real at: 0             // де палець; значення може округлитись або запізнитись
    property real shown: held ? at : v
    Behavior on shown { SmoothedAnimation { velocity: -1; duration: area.pressed ? 130 : 320 } }
    signal moved(real v)
    height: 20
    Timer { id: rest; interval: 200 }
    Rectangle {
        id: rail
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; radius: height / 2; color: Theme.fade(0.12)
        height: area.containsMouse || area.pressed ? 12 : 8
        Behavior on height { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
        Rectangle {
            width: parent.height + (parent.width - parent.height) * s.shown
            height: parent.height; radius: height / 2; color: s.cfg.color1
            opacity: s.active ? 1 : 0.4
            Behavior on opacity { NumberAnimation { duration: 350 * Load.k } }
        }
    }
    Rectangle {
        property real d: area.pressed ? 22 : area.containsMouse ? 18 : 0
        Behavior on d { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
        visible: d > 1; width: d; height: d; radius: d / 2; color: s.cfg.color1
        x: rail.height / 2 + (s.width - rail.height) * s.shown - d / 2; anchors.verticalCenter: parent.verticalCenter
        Rectangle { anchors.centerIn: parent; width: parent.d * 0.4; height: width; radius: width / 2; color: Theme.bg }
    }
    MouseArea {
        id: area
        anchors.fill: parent; hoverEnabled: true; preventStealing: true
        function pick(e, fresh) { s.at = Math.max(0, Math.min(1, (e.x - 6) / (width - 12))); Sfx.slide(s.at, fresh); s.moved(s.at) }
        onPressed: e => pick(e, true)
        onPositionChanged: e => { if (pressed) pick(e, false) }
        onReleased: rest.restart()
        onCanceled: rest.restart()
    }
}
