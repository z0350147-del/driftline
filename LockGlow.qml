import QtQuick

// кольорова пляма світла для екрана замка
Canvas {
    property color tint
    onTintChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), r = width / 2
        c.reset()
        c.translate(0, height / 2); c.scale(1, height / width); c.translate(0, -r)
        const g = c.createRadialGradient(r, r, 0, r, r, r)
        g.addColorStop(0, Qt.rgba(tint.r, tint.g, tint.b, tint.a))
        g.addColorStop(1, Qt.rgba(tint.r, tint.g, tint.b, 0))
        c.fillStyle = g
        c.fillRect(0, 0, width, width)
    }
}
