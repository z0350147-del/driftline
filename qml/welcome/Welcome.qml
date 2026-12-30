import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// вікно вітання: лише для найпершого запуску оболонки
PanelWindow {
    id: w
    signal reveal()
    signal done()
    property color accent
    function cut() { Sfx.greet(false); view.skip() }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: Screens.over
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: view.leaving ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    color: "transparent"
    WelcomeView {
        id: view
        anchors.fill: parent; accent: w.accent; focus: true
        onReveal: w.reveal(); onDone: w.done(); onSound: Sfx.greet(true)
        Keys.onPressed: e => { if (e.key === Qt.Key_Escape || e.key === Qt.Key_Return || e.key === Qt.Key_Space) w.cut() }
        MouseArea { anchors.fill: parent; enabled: !view.leaving; onClicked: w.cut() }
    }
}
