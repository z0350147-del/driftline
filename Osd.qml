import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: osd
    property var cfg
    property var s
    property bool shown: false
    property bool ready: false
    visible: cfg.osd && (shown || pill.opacity > 0)
    anchors { top: cfg.osdTop; bottom: !cfg.osdTop }
    margins { top: 64; bottom: 48 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {}
    color: "transparent"
    implicitWidth: 280; implicitHeight: 48
    function flash() { if (ready) { shown = true; hide.restart() } }
    Timer { interval: 2000; running: true; onTriggered: osd.ready = true }
    Timer { id: hide; interval: 1400; onTriggered: osd.shown = false }
    Connections { target: osd.s; function onVolumeChanged() { osd.flash() } function onMutedChanged() { osd.flash() } }
    Rectangle {
        id: pill
        anchors.fill: parent; radius: 24; color: osd.cfg.background
        opacity: osd.shown ? 1 : 0
        scale: osd.shown ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
        Icon { x: 16; y: 14; name: osd.s.muted ? "mute" : "volume" }
        Rectangle {
            x: 50; y: 21; width: 170; height: 6; radius: 3; color: Theme.fade(0.15)
            Rectangle { width: parent.width * Math.min(1, osd.s.volume); height: 6; radius: 3; color: osd.cfg.color1; Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
        }
        T { x: 232; anchors.verticalCenter: parent.verticalCenter; text: Math.round(osd.s.volume * 100) + "%" }
    }
}
