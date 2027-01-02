import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    property real t: 0      // секунди від півночі
    function sync() { const n = new Date(); t = n.getHours() * 3600 + n.getMinutes() * 60 + n.getSeconds() }
    Component.onCompleted: sync()
    Timer { interval: 1000; repeat: true; running: v.live && v.visible; onTriggered: v.sync() }
    component Hand: Item {
        property real turn
        property real len
        property real w
        property color color
        property real tail: 0
        anchors.centerIn: parent; rotation: turn
        // без Behavior на переході через північ стрілка не крутиться назад
        Behavior on rotation { RotationAnimation { duration: 350 * Load.k; direction: RotationAnimation.Shortest; easing.type: Load.back } }
        Rectangle { x: -parent.w / 2; y: -parent.len; width: parent.w; height: parent.len + parent.tail; radius: width / 2; color: parent.color; antialiasing: true }
    }
    Item {
        visible: v.look !== "arcs"; anchors.fill: parent
        Repeater {
            model: v.look === "classic" ? 12 : 60
            Item { id: mk; required property int index; anchors.centerIn: parent; rotation: index * (v.look === "classic" ? 30 : 6)
                readonly property bool big: v.look === "classic" ? index % 3 === 0 : index % 5 === 0
                Rectangle { antialiasing: true; x: -width / 2; y: -100; width: v.look === "classic" ? 4 : 2; height: v.look === "classic" ? (mk.big ? 16 : 7) : (mk.big ? 7 : 4); radius: 2; color: Theme.fade(mk.big ? 0.85 : 0.3) } }
        }
        Repeater {
            model: v.look === "numbers" ? 12 : 0
            T { required property int index
                readonly property real a: (index + 1) * Math.PI / 6
                x: 110 + 80 * Math.sin(a) - width / 2; y: 110 - 80 * Math.cos(a) - height / 2; text: index + 1; font { pixelSize: 16; bold: (index + 1) % 3 === 0 } opacity: (index + 1) % 3 ? 0.6 : 1 }
        }
        Hand { turn: v.t / 120 % 360; len: 50; w: 8; color: v.look === "classic" ? v.accent : Theme.text }
        Hand { turn: v.t / 10 % 360; len: v.look === "classic" ? 76 : 66; w: 5; color: Theme.text }
        Hand { turn: v.t * 6 % 360; len: 84; w: 2; tail: 18; color: v.accent }
        Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: v.accent; border { width: 3; color: Theme.bg } }
    }
    Item {
        visible: v.look === "arcs"; anchors.fill: parent
        WgRing { anchors.fill: parent; inset: 14; thick: 14; tint: v.accent; value: v.t % 60 / 60 }
        WgRing { anchors.fill: parent; inset: 34; thick: 14; tint: Theme.text; value: v.t % 3600 / 3600 }
        WgRing { anchors.fill: parent; inset: 54; thick: 14; tint: Qt.alpha(v.accent, 0.55); value: v.t % 43200 / 43200 }
        T { anchors.centerIn: parent; text: Qt.formatTime(v.s.now, "HH:mm"); font { pixelSize: 20; bold: true } }
    }
}
