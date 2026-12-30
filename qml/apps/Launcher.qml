import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

Scope {
    id: launcher
    property var cfg
    property var opts
    property bool open: false
    function toggle() { open = !open; if (open) view.start() }
    function emoji() { if (open && view.emoji) { open = false; return } open = true; view.start(); view.emoji = true }
    IpcHandler { target: "launcher"; function toggle(): void { launcher.toggle() } function emoji(): void { launcher.emoji() } }
    Sheet {
        cfg: launcher.cfg; open: launcher.open; boxWidth: launcher.opts.launcherWidth
        onDismissed: launcher.open = false
        LaunchView { id: view; shown: launcher.open; anchors.fill: parent; cfg: launcher.cfg; opts: launcher.opts; onClosed: launcher.open = false }
    }
}
