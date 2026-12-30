import QtQuick
import QtQuick.Shapes

// фігурки: кожен символ закручується у свою форму
PassBase {
    id: w
    pitch: 36
    readonly property int seed: Math.floor(Math.random() * 7)
    readonly property var forms: [
        "M12 3 A9 9 0 1 0 12.01 3 Z",
        "M12 4.5 L20.5 19 H3.5 Z",
        "M5 5 H19 V19 H5 Z",
        "M12 2 C13 8 16 11 22 12 C16 13 13 16 12 22 C11 16 8 13 2 12 C8 11 11 8 12 2 Z",
        "M8 4 H16 L20.5 12 L16 20 H8 L3.5 12 Z",
        "M12 5.4 A4.9 4.9 0 0 1 18.6 12 A4.9 4.9 0 0 1 12 18.6 A4.9 4.9 0 0 1 5.4 12 A4.9 4.9 0 0 1 12 5.4 Z",
        "M12 3 L21 12 L12 21 L3 12 Z"]
    Repeater {
        model: 32
        Item {
            id: cell
            required property int index
            readonly property bool on: index < w.count
            property real p: on ? 1 : 0
            Behavior on p { NumberAnimation { duration: cell.on ? 460 : w.bad ? 480 : 190; easing.type: cell.on ? Easing.OutBack : w.bad ? Easing.InCubic : Easing.InCubic; easing.overshoot: 2.2 } }
            readonly property real drop: w.bad && !on ? 1 - p : 0
            x: w.start + (index + 0.5) * w.step; y: w.height / 2 + drop * 46 - 13 * w.hop(index)
            Behavior on x { enabled: cell.p > 0.05; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            visible: p > 0.01 && !w.blind
            opacity: Math.min(1, p * 1.5)
            rotation: drop * (index % 2 ? 90 : -90) + (w.bad ? 0 : (1 - p) * -200) + 180 * w.melt
            scale: Math.min(1, (w.step - 4) / 24) * (w.bad && !on ? 1 : Math.max(0, p)) * (1 + 0.12 * w.melt)
            Loader {
                active: cell.visible; x: -12; y: -12
                sourceComponent: Shape {
                    width: 24; height: 24; preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: w.ink(cell.index); strokeColor: fillColor; strokeWidth: 3; joinStyle: ShapePath.RoundJoin
                        PathSvg { path: w.forms[(w.seed + cell.index * 3) % w.forms.length] }
                    }
                }
            }
        }
    }
}
