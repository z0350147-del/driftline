import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: w
    property var cfg
    property bool paused: false   // під замком сніг не рахується
    visible: cfg.snow
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    mask: Region {}
    color: "transparent"
    Snow { anchors.fill: parent; running: w.visible && !w.paused }
}
