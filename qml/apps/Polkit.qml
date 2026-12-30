import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import QtQuick
import qs.qml.core

// запит пароля адміністратора. Пароль іде лише в polkit, ніде не зберігається
Scope {
    id: p
    property var cfg
    PolkitAgent { id: agent }
    LazyLoader {
        active: agent.isActive
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            exclusiveZone: Screens.over
            color: "#99000000"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "driftline-polkit"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            PolkitCard { anchors.centerIn: parent; cfg: p.cfg; flow: agent.flow }
        }
    }
}
