import QtQuick
import qs.qml.core

Canvas {
    id: v
    property var cfg
    property var levels: []
    property bool playing: false
    property var cur: new Array(40).fill(0)
    property var peak: new Array(40).fill(0)
    property bool moving: false

    // вгору швидко, вниз повільно; піки падають окремо
    readonly property bool go: visible && (playing || moving)
    FrameAnimation { running: v.go && !Load.low; onTriggered: v.step(frameTime) }
    Timer { interval: 50; repeat: true; running: v.go && Load.low; onTriggered: v.step(0.05) }
    function step(dt) {
        const k = 1 - cfg.vizSmooth * 0.7
        const l = playing ? levels : []
        let max = 0
        for (let i = 0; i < 40; i++) {
            const t = ((l[i - 1] || 0) + 2 * (l[i] || 0) + (l[i + 1] || 0)) / 400
            const speed = (t > cur[i] ? 28 : 8) * k
            cur[i] += (t - cur[i]) * (1 - Math.exp(-dt * speed))
            peak[i] = Math.max(cur[i], peak[i] - dt * 0.45)
            max = Math.max(max, peak[i])
        }
        moving = max > 0.005
        requestPaint()
    }
    onPlayingChanged: moving = true
    Connections {
        target: v.cfg
        function onColor1Changed() { v.requestPaint() }
        function onVizStyleChanged() { v.requestPaint() }
    }
    onPaint: {
        const c = getContext("2d")
        c.reset()
        c.fillStyle = cfg.color1
        c.strokeStyle = cfg.color1
        const step = width / 40, w = Math.max(2, step * 0.56)
        if (cfg.vizStyle === "wave") {
            const px = i => i * width / 39, py = i => height - 4 - cur[i] * (height - 8)
            const line = () => {
                c.moveTo(0, py(0))
                for (let i = 1; i < 40; i++)
                    c.quadraticCurveTo(px(i - 1), py(i - 1), (px(i - 1) + px(i)) / 2, (py(i - 1) + py(i)) / 2)
                c.lineTo(width, py(39))
            }
            c.globalAlpha = 0.22
            c.beginPath(); line(); c.lineTo(width, height); c.lineTo(0, height); c.fill()
            c.globalAlpha = 1; c.lineWidth = 2.5
            c.beginPath(); line(); c.stroke()
            return
        }
        for (let i = 0; i < 40; i++) {
            const x = i * step + (step - w) / 2
            if (cfg.vizStyle === "dots") {
                const rows = Math.max(1, Math.floor(height / (w + 2)))
                const lit = cur[i] * rows, top = Math.round(peak[i] * (rows - 1))
                for (let r = 0; r < rows; r++) {
                    c.globalAlpha = r === 0 || r < lit ? 1 : r === top ? 0.7 : 0.1
                    c.beginPath()
                    c.arc(x + w / 2, height - w / 2 - r * (w + 2), w / 2, 0, 6.2832)
                    c.fill()
                }
                continue
            }
            const mirror = cfg.vizStyle === "mirror"
            const h = w + cur[i] * (height - w)
            c.globalAlpha = 0.45 + 0.55 * Math.min(1, cur[i] * 1.6)
            c.beginPath()
            c.roundedRect(x, mirror ? (height - h) / 2 : height - h, w, h, w / 2, w / 2)
            c.fill()
        }
    }
}
