import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core
import qs.qml.ai

// курсор ШІ: власний, не рухає твій. Вигляд із налаштувань (AiArrow)
PanelWindow {
    id: w
    property var cfg
    property var at: false
    property bool up: false
    screen: Quickshell.screens.find(s => s.name === at?.mon) ?? Quickshell.screens[0]
    visible: up
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {}          // клац проходить крізь нього
    color: "transparent"
    Connections {
        target: Ai
        function onPoint(p) {
            if (p === "gone") { away.stop(); w.up = false; return }      // перед знімком
            if (!p && w.at?.stay && Ai.voiceLive) return      // сказали лишитись
            if (!p) { away.interval = 500; away.restart(); return }
            away.stop()
            if (!w.up) { tip.x = w.at ? w.at.x : p.x + 160; tip.y = w.at ? w.at.y : p.y + 120 }
            w.at = p; w.up = true
            Qt.callLater(() => { tip.ms = p.ms ?? 460; tip.x = p.x; tip.y = p.y })
            if (!p.stay) { away.interval = 60000; away.restart() }
        }
        // дія скінчилась: трохи постоїть і зникне
        function onStepChanged() { if (Ai.step === "" && w.up && !Ai.asking && !w.at?.stay) { away.interval = 2500; away.restart() } }
    }
    Timer { id: away; onTriggered: w.up = false }
    Item {
        id: tip
        property int ms: 460
        Behavior on x { NumberAnimation { duration: tip.ms; easing.type: tip.ms < 60 ? Easing.Linear : Easing.InOutCubic } }
        Behavior on y { NumberAnimation { duration: tip.ms; easing.type: tip.ms < 60 ? Easing.Linear : Easing.InOutCubic } }
        AiArrow { cfg: w.cfg }
    }
}
