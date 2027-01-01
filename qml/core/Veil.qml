import Quickshell
import Quickshell.Wayland
import QtQuick

// прозоре вікно на весь екран: ловить клац повз меню там, де менеджер вікон сам про нього не каже
PanelWindow {
    id: v
    signal hit()
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore; color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: v.hit() }
}
