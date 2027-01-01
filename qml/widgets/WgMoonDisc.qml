import QtQuick

// Місяць у потрібній фазі. phase: 0 новий, 0.5 повня, 1 знову новий
Item {
    id: m
    property real phase: 0
    property color tint
    onPhaseChanged: disc.requestPaint()
    onTintChanged: disc.requestPaint()
    onWidthChanged: disc.requestPaint()
    // малюємо втричі більшим: у збільшеному віджеті край лишається чітким
    Canvas {
        id: disc
        width: m.width * 3; height: m.height * 3; scale: 1 / 3; transformOrigin: Item.TopLeft
        layer.enabled: true; layer.smooth: true; layer.mipmap: true
        onPaint: {
            const c = getContext("2d"), r = width / 2 - 1, up = m.phase <= 0.5, q = Math.cos(2 * Math.PI * m.phase), side = up ? 1 : -1
            c.reset(); c.translate(width / 2, height / 2)
            c.fillStyle = Qt.alpha(m.tint, 0.14); c.beginPath(); c.arc(0, 0, r, 0, 2 * Math.PI); c.fill()
            // освітлена частина: край диска й межа тіні
            c.beginPath()
            for (let i = 0; i <= 48; i++) { const a = -Math.PI / 2 + Math.PI * i / 48; c.lineTo(side * r * Math.cos(a), r * Math.sin(a)) }
            for (let i = 48; i >= 0; i--) { const a = -Math.PI / 2 + Math.PI * i / 48; c.lineTo(side * r * q * Math.cos(a), r * Math.sin(a)) }
            c.closePath(); c.fillStyle = m.tint; c.fill(); c.clip()
            c.fillStyle = "rgba(0,0,0,0.13)"
            for (const k of [[-0.35, -0.3, 0.22], [0.25, -0.45, 0.13], [0.4, 0.1, 0.2], [-0.1, 0.35, 0.26], [-0.55, 0.25, 0.1], [0.05, -0.08, 0.1], [0.35, 0.58, 0.12]]) { c.beginPath(); c.arc(k[0] * r, k[1] * r, k[2] * r, 0, 2 * Math.PI); c.fill() }
        }
    }
}
