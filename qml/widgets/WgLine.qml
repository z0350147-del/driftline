import QtQuick
import QtQuick.Shapes
import qs.qml.core

// графік: плавна лінія із заливкою. З scrolling історія неперервно пливе ліворуч
WgScroll {
    id: g
    property var values: []
    property real top0: 1           // значення, що відповідає верху
    property real ceiling: top0
    property color tint
    property bool fill: true
    property bool scrolling: false
    step: scrolling && values.length > 2 ? width / (values.length - 2) : 0
    clip: step > 0
    onTop0Changed: ceiling = top0
    Behavior on ceiling { enabled: g.live && g.visible && !Load.heavy; NumberAnimation { duration: 450 * Load.k; easing.type: Easing.OutCubic } }
    readonly property string line: {
        const v = values, n = v.length
        if (n < 2) return ""
        const px = i => g.step ? g.step * i : width * i / (n - 1), py = i => height - 2 - (height - 4) * Math.max(0, Math.min(1, v[i] / Math.max(0.0001, ceiling)))
        let p = "M0 " + py(0)
        for (let i = 1; i < n; i++) { const m = (px(i - 1) + px(i)) / 2; p += " C" + m + " " + py(i - 1) + " " + m + " " + py(i) + " " + px(i) + " " + py(i) }
        return p
    }
    Shape {
        width: g.width + g.step; height: g.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient { y1: 0; y2: g.height
                GradientStop { position: 0; color: Qt.alpha(g.tint, g.fill ? 0.45 : 0) }
                GradientStop { position: 1; color: Qt.alpha(g.tint, 0) } }
            PathSvg { path: g.line ? g.line + " V" + g.height + " H0 Z" : "" }
        }
        ShapePath { strokeColor: g.tint; strokeWidth: 2.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: g.line } }
    }
}
