import QtQuick
import QtQuick.Shapes

// одна хвиля лого: два періоди, що зсуваються вбік
Shape {
    id: wave
    property var logo
    property real base
    property real amp
    property real shift
    property color upper
    property color lower
    readonly property real u: logo.width
    width: u * 2; height: u
    x: -u * (((shift % 1) + 1) % 1)
    y: (1 - logo.level) * u * 0.5
    preferredRendererType: Shape.CurveRenderer
    readonly property string line: {
        let p = "M0 " + u * base
        for (let n = 1; n <= 64; n++) p += " L" + u * 2 * n / 64 + " " + u * (base + amp * Math.sin(logo.tau * n / 32))
        return p + " V" + u * 1.6 + " H0 Z"
    }
    ShapePath {
        strokeColor: "transparent"
        fillGradient: LinearGradient {
            y1: wave.u * (wave.base - wave.amp); y2: wave.u
            GradientStop { position: 0; color: wave.upper }
            GradientStop { position: 1; color: wave.lower }
        }
        PathSvg { path: wave.line }
    }
}
