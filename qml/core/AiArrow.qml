import QtQuick
import QtQuick.Shapes
import qs.qml.core
import qs.qml.ai

// стрілка ШІ: форма, колір і підпис із налаштувань. Вістря в точці (0, 0)
Item {
    id: a
    property var cfg
    property string shape: cfg?.aiCursorShape ?? "arrow"
    property string paint: cfg?.aiCursorColor ?? "auto"
    property bool named: cfg?.aiCursorName ?? true
    property real size: cfg?.aiCursorSize ?? 1
    readonly property var shapes: ({
        arrow: "M 0 0 L 0 25 L 6.5 19 L 11 29 L 15.5 27 L 11 17.5 L 19.5 17.5 Z",
        dart: "M 0 0 L 25 10 L 12 13 L 8.5 26 Z",
        soft: "M 0 0 L 22 8 Q 26 10 22 12 L 14 14 L 12 22 Q 10 26 8 22 Z",
        drop: "M 0 0 L 14 4 C 24 7 26 17 20 23 C 14 29 6 25 4 16 Z"
    })
    // «auto»: колір того, хто зараз відповідає
    readonly property color tone: paint !== "auto" ? paint : ({ claude: "#d97757", gemini: "#4285f4", openai: "#10a37f" })[Ai.by] ?? "#8e8e93"
    Item {
        scale: a.size; transformOrigin: Item.TopLeft
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: a.tone; strokeColor: "#ffffff"; strokeWidth: 1.6; joinStyle: ShapePath.RoundJoin
                PathSvg { path: a.shapes[a.shape] ?? a.shapes.arrow }
            }
        }
        Rectangle {
            visible: a.named; x: 17; y: 27; width: tag.implicitWidth + 16; height: 21; radius: 7; color: a.tone
            T { id: tag; anchors.centerIn: parent; text: Ai.who[Ai.by]?.name ?? "AI"; color: Qt.colorEqual(a.tone, "#ffffff") ? "#14131b" : "#ffffff"; font { pixelSize: 12; bold: true } }
        }
    }
}
