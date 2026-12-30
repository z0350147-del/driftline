import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// історія буфера обміну: дані збирає cliphist
Scope {
    id: clip
    property var cfg
    property bool open: false
    signal copied()
    function toggle() { open = !open; if (open) view.start() }
    IpcHandler { target: "clipboard"; function toggle(): void { clip.toggle() } }
    Sheet {
        cfg: clip.cfg; open: clip.open; boxWidth: 620; boxHeight: 520
        onDismissed: clip.open = false
        ClipView {
            id: view
            anchors.fill: parent; cfg: clip.cfg; active: clip.open
            onClosed: clip.open = false
            onCopied: { clip.open = false; clip.copied() }
        }
    }
}
