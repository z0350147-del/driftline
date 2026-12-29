import QtQuick
Item {
    id: s
    property var cfg
    property real value: 0
    property bool active: true
    readonly property real v: Math.max(0, Math.min(1, value))
    signal moved(real v)
    height: 20
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; radius: height / 2; color: Theme.fade(0.12)
        height: area.containsMouse || area.pressed ? 12 : 8
        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        Rectangle {
            width: parent.height + (parent.width - parent.height) * s.v
            height: parent.height; radius: height / 2; color: s.cfg.color1
            opacity: s.active ? 1 : 0.4
            Behavior on width { enabled: !area.pressed; NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 350 } }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent; hoverEnabled: true; preventStealing: true
        function pick(e) { s.moved(Math.max(0, Math.min(1, e.x / width))) }
        onPressed: e => pick(e)
        onPositionChanged: e => { if (pressed) pick(e) }
    }
}
