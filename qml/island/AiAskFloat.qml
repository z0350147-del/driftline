import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core
import qs.qml.ai

// запит дозволу, коли меню закрите: картка під островом. Меню не відкривається, фокус лишається у твоєму вікні
PanelWindow {
    id: w
    property var cfg
    property bool shown: false
    visible: shown && !!Ai.asking
    anchors.top: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    implicitWidth: 626; implicitHeight: card.height + 82
    color: "transparent"
    mask: Region { x: back.x; y: back.y; width: back.width; height: back.height }
    onVisibleChanged: if (visible) drop.restart()
    Rectangle {
        id: back
        x: 0; y: 58; width: 626; height: card.height + 24; radius: 30; color: Theme.bg
        transform: Translate { id: fall }
        ParallelAnimation {
            id: drop
            NumberAnimation { target: fall; property: "y"; from: -30; to: 0; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: back; property: "opacity"; from: 0; to: 1; duration: 200 }
        }
        AiAsk { id: card; x: 12; y: 12; cfg: w.cfg; it: Ai.asking; onAnswer: (ok, always) => Ai.reply(ok, always) }
    }
}
