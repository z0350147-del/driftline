import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: launcher
    property var cfg
    property var opts
    property bool open: false
    function toggle() { open = !open; if (open) view.start() }
    IpcHandler { target: "launcher"; function toggle(): void { launcher.toggle() } }
    Sheet {
        cfg: launcher.cfg; open: launcher.open; boxWidth: launcher.opts.launcherWidth
        onDismissed: launcher.open = false
        LaunchView { id: view; anchors.fill: parent; cfg: launcher.cfg; opts: launcher.opts; onClosed: launcher.open = false }
    }
}
