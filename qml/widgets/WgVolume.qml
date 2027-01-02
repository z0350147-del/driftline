import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// гучність: тягни, крути коліщатком, клік вимикає звук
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
    readonly property real val: s.muted ? 0 : Math.max(0, Math.min(1, s.volume))
    readonly property string txt: Math.round(s.volume * 100) + "%"
    readonly property string icon: s.muted ? "mute" : "volume"
    function step(e) { s.setVolume(s.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05)) }
    function mute() { if (s.sink?.audio) s.sink.audio.muted = !s.sink.audio.muted }
    ClippingRectangle {
        visible: v.look === "pill"; anchors.fill: parent; anchors.margins: 10; radius: 24; color: Theme.fade(0.1)
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * v.val; color: v.accent; Behavior on height { NumberAnimation { duration: 160 * Load.k; easing.type: Easing.OutCubic } } }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 14; text: v.txt; color: v.val > 0.88 ? Theme.bg : Theme.text; font.bold: true }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 38; width: 24; height: 24; name: v.icon; tint: v.val > 0.12 ? Theme.bg : Theme.text }
        MouseArea { anchors.fill: parent; onWheel: e => v.step(e); onPressed: e => v.s.setVolume(1 - e.y / height); onPositionChanged: e => v.s.setVolume(1 - e.y / height) }
    }
    Item {
        visible: v.look === "ring"; anchors.fill: parent
        WgRing { anchors.fill: parent; inset: 12; thick: 12; tint: v.accent; value: v.val }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 54; width: 30; height: 30; name: v.icon }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 94; text: v.txt; font { pixelSize: 22; bold: true } }
        MouseArea { anchors.fill: parent; onWheel: e => v.step(e); onClicked: v.mute() }
    }
    Item {
        visible: v.look === "bar"; anchors.fill: parent
        WgKey { x: 18; y: 24; icon: v.icon; tint: v.accent; on: !v.s.muted; onClicked: v.mute() }
        Rectangle {
            x: 76; y: 38; width: 170; height: 14; radius: 7; color: Theme.fade(0.12)
            Rectangle { width: Math.max(14, parent.width * v.val); height: 14; radius: 7; color: v.accent; Behavior on width { NumberAnimation { duration: 160 * Load.k; easing.type: Easing.OutCubic } } }
            MouseArea { anchors.fill: parent; anchors.margins: -12; onWheel: e => v.step(e); onPressed: e => v.s.setVolume((e.x - 12) / 170); onPositionChanged: e => v.s.setVolume((e.x - 12) / 170) }
        }
        T { anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter; text: v.txt; font { pixelSize: 16; bold: true } }
    }
}
