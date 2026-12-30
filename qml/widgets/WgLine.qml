import QtQuick
import QtQuick.Shapes

// графік: плавна лінія із заливкою
Shape {
    id: g
    property var values: []
    property real top0: 1           // значення, що відповідає верху
    property color tint
    property bool fill: true
    preferredRendererType: Shape.CurveRenderer
    readonly property string line: {
        const v = values, n = v.length
        if (n < 2) return ""
        const px = i => width * i / (n - 1), py = i => height - 2 - (height - 4) * Math.max(0, Math.min(1, v[i] / Math.max(0.0001, top0)))
        let p = "M0 " + py(0)
        for (let i = 1; i < n; i++) { const m = (px(i - 1) + px(i)) / 2; p += " C" + m + " " + py(i - 1) + " " + m + " " + py(i) + " " + px(i) + " " + py(i) }
        return p
    }
    ShapePath {
        strokeColor: "transparent"
        fillGradient: LinearGradient { y1: 0; y2: g.height
            GradientStop { position: 0; color: Qt.alpha(g.tint, g.fill ? 0.45 : 0) }
            GradientStop { position: 1; color: Qt.alpha(g.tint, 0) } }
        PathSvg { path: g.line ? g.line + " V" + g.height + " H0 Z" : "" }
    }
    ShapePath { strokeColor: g.tint; strokeWidth: 2.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: g.line } }
}
