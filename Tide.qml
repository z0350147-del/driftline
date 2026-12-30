import Quickshell.Widgets
import QtQuick

// вертикальний повзунок, у якому хлюпає вода
ClippingRectangle {
    id: tide
    property var cfg
    property string icon
    property real value: 0
    property bool off: false
    property bool active: true
    property bool bare: false     // лише вода, без значка й кліків
    property real at: 0
    readonly property real seen: area.pressed || rest.running ? at : value
    signal moved(real v)
    Timer { id: rest; interval: 200 }
    width: 96; height: 204; radius: 32
    Waves {
        anchors.fill: parent; level: Math.max(0, Math.min(1, tide.seen)); tint: tide.off ? "#48484a" : tide.cfg.color1
        running: tide.active && tide.visible && !tide.off && level > 0
        Behavior on level { SmoothedAnimation { velocity: -1; duration: area.pressed ? 150 : 320 } }
    }
    Icon { visible: !tide.bare; anchors.horizontalCenter: parent.horizontalCenter; y: 164; width: 24; height: 24; name: tide.icon; tint: tide.value > 0.15 && !tide.off ? Theme.bg : Theme.text }
    T { visible: !tide.bare; anchors.horizontalCenter: parent.horizontalCenter; y: 16; text: Math.round(tide.seen * 100) + "%"; color: tide.value > 0.9 && !tide.off ? Theme.bg : Theme.text }
    MouseArea {
        id: area
        anchors.fill: parent; preventStealing: true; enabled: !tide.bare
        function set(y, fresh) { tide.at = Math.max(0, Math.min(1, 1 - y / height)); Sfx.slide(tide.at, fresh); tide.moved(tide.at) }
        onPressed: e => set(e.y, true)
        onPositionChanged: e => set(e.y, false)
        onReleased: rest.restart()
        onCanceled: rest.restart()
    }
}
