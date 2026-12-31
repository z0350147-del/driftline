import QtQuick
import QtQuick.Shapes

// суцільна фігура: коло з n пелюстками. depth: наскільки глибокі заглибини
Shape {
    id: b
    property int petals: 12
    property real depth: 0.06
    property color fill
    property real turn: 0           // градуси
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1; fillColor: b.fill
        PathPolyline { path: {
            const o = [], r = Math.min(b.width, b.height) / 2, m = r / (1 + b.depth), n = 240
            for (let i = 0; i <= n; i++) { const a = i / n * 2 * Math.PI, q = m * (1 + b.depth * Math.cos(b.petals * a)), t = a + b.turn * Math.PI / 180; o.push(Qt.point(b.width / 2 + q * Math.sin(t), b.height / 2 - q * Math.cos(t))) }
            return o } }
    }
}
