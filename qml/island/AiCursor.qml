import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import qs.qml.core
import qs.qml.ai

// курсор ШІ: власний, не рухає твій. Звичайна стрілка кольору того, хто відповідає, з його ім'ям
PanelWindow {
    id: w
    property var at: false
    property bool up: false
    readonly property color tone: ({ claude: "#d97757", gemini: "#4285f4", openai: "#10a37f", ollama: "#8e8e93" })[Ai.by] ?? "#8e8e93"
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
            if (!p) { away.interval = 500; away.restart(); return }
            away.stop()
            if (!w.up) { tip.x = w.at ? w.at.x : p.x + 160; tip.y = w.at ? w.at.y : p.y + 120 }
            w.at = p; w.up = true
            Qt.callLater(() => { tip.x = p.x; tip.y = p.y })
            away.interval = 60000; away.restart()
        }
        // дія скінчилась: трохи постоїть і зникне
        function onStepChanged() { if (Ai.step === "" && w.up && !Ai.asking) { away.interval = 2500; away.restart() } }
    }
    Timer { id: away; onTriggered: w.up = false }
    Item {
        id: tip
        Behavior on x { NumberAnimation { duration: 460; easing.type: Easing.InOutCubic } }
        Behavior on y { NumberAnimation { duration: 460; easing.type: Easing.InOutCubic } }
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: w.tone; strokeColor: "#ffffff"; strokeWidth: 1.6; joinStyle: ShapePath.RoundJoin
                PathSvg { path: "M 0 0 L 0 25 L 6.5 19 L 11 29 L 15.5 27 L 11 17.5 L 19.5 17.5 Z" }
            }
        }
        Rectangle {
            x: 17; y: 27; width: tag.implicitWidth + 16; height: 21; radius: 7; color: w.tone
            T { id: tag; anchors.centerIn: parent; text: Ai.who[Ai.by]?.name ?? "AI"; color: "#ffffff"; font { pixelSize: 12; bold: true } }
        }
    }
}
