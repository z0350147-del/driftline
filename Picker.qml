import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: p
    property var cfg
    property bool open: false
    property real k: open ? 1 : 0
    Behavior on k { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    onOpenChanged: if (open) { Thumbs.warm(sheet.folder); Qt.callLater(sheet.grab) }

    IpcHandler {
        target: "wallpapers"
        function toggle(): void { p.open = !p.open }
    }

    PanelWindow {
        visible: p.k > 0.001
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Qt.rgba(0, 0, 0, 0.45 * p.k)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: p.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: p.open = false }
        PickerView {
            id: sheet
            anchors.horizontalCenter: parent.horizontalCenter
            // панель виїжджає знизу й так само ховається
            y: parent.height - (height + 24) * p.k
            opacity: p.k
            cfg: p.cfg
            folder: p.cfg.wallpaperDir || Quickshell.env("HOME") + "/Pictures/Wallpapers"
            onPicked: path => Quickshell.execDetached(["bash", Quickshell.shellPath("wall.sh"), path])
            onClosed: p.open = false
        }
    }
}
