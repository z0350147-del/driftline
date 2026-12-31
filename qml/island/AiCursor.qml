import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core
import qs.qml.ai

// курсор ШІ: власний, не рухає твій. Показує, куди він зараз клацне
PanelWindow {
    id: w
    property color accent
    property var at: false
    property bool up: false
    screen: Quickshell.screens.find(s => s.name === at?.mon) ?? Quickshell.screens[0]
    visible: up
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {}
    color: "transparent"
    Connections {
        target: Ai
        function onPoint(p) {
            if (!p) { away.restart(); return }
            away.stop()
            if (!w.up) { tip.x = w.width / 2 || 600; tip.y = w.height || 800 }
            w.at = p; w.up = true
            Qt.callLater(() => { tip.x = p.x; tip.y = p.y })
        }
    }
    Timer { id: away; interval: 600; onTriggered: w.up = false }
    Item {
        id: tip
        Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
        Behavior on y { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
        // кільце пульсує там, де буде клац
        Rectangle {
            x: -18; y: -18; width: 36; height: 36; radius: 18; color: "transparent"; border { width: 3; color: w.accent }
            NumberAnimation on scale { running: w.visible; loops: Animation.Infinite; from: 0.5; to: 1.6; duration: 900 }
            NumberAnimation on opacity { running: w.visible; loops: Animation.Infinite; from: 0.9; to: 0; duration: 900 }
        }
        Rectangle { x: -14; y: -12; width: 40; height: 40; radius: 20; color: Theme.bg; border { width: 2; color: w.accent } }
        Icon { x: -7; y: -4; width: 30; height: 30; name: "cursor"; solid: true; tint: w.accent }
        Rectangle { x: 18; y: 22; width: tag.implicitWidth + 14; height: 20; radius: 10; color: w.accent
            T { id: tag; anchors.centerIn: parent; text: L.t("ШІ"); color: Theme.bg; font { pixelSize: 11; bold: true } } }
    }
}
