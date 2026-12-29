import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: w
    signal reveal()
    signal done()
    property string kind
    property color accent
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {}
    color: "transparent"
    SplashView { anchors.fill: parent; kind: w.kind; accent: w.accent; onReveal: w.reveal(); onDone: w.done() }
}
