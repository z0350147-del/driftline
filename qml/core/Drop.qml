import QtQuick

// крапля: набухає з острова, тягне водяну перемичку, відривається й стає карткою
Item {
    id: d
    property bool open: false
    property bool first: true        // тільки перша картка з'єднана з островом
    property bool water: true
    property real cardWidth: 500
    property real cardHeight: 84
    property color tint: "#000000"
    default property alias content: inner.data
    signal closed()

    readonly property int gap: first ? 28 : 0
    property real p: open ? 1 : 0
    Behavior on p { NumberAnimation { duration: d.water ? (d.open ? 720 : 460) : 220 } }
    onPChanged: { neck.requestPaint(); if (p === 0 && !open) closed() }

    function clamp(v) { return Math.max(0, Math.min(1, v)) }
    function smooth(v) { const t = clamp(v); return t * t * (3 - 2 * t) }
    function back(v) { const t = clamp(v) - 1; return 1 + t * t * (2.4 * t + 1.4) }

    readonly property real fall: water && first ? smooth(p / 0.6) : 1
    readonly property real grow: water ? back((p - 0.5) / 0.5) : 1
    readonly property real blobW: 30 + (cardWidth - 30) * grow
    readonly property real blobH: 30 + (cardHeight - 30) * grow
    readonly property real blobY: first ? -16 + (gap + 16) * fall : 0

    height: gap + cardHeight * clamp(p * 1.6)
    Behavior on cardHeight { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }

    Canvas {
        id: neck
        width: d.width; height: 64
        visible: d.water && d.first && d.p > 0 && d.p < 0.999
        onPaint: {
            const c = getContext("2d")
            c.reset()
            const edge = 14, top = d.blobY, far = top - edge
            const s = d.clamp(far / 13)          // 0 злиті, 1 розірвались
            const y2 = Math.min(Math.max(edge, top) + 9, top + d.blobH / 2)
            if (s >= 1 || d.p <= 0 || y2 <= edge) return
            const cx = width / 2, a = 30 - 16 * s, mid = 13 * (1 - s)
            const my = (edge + y2) / 2
            c.fillStyle = d.tint
            c.beginPath()
            c.moveTo(cx - a, edge - 2)
            c.bezierCurveTo(cx - mid, edge, cx - mid, my, cx - mid, my)
            c.bezierCurveTo(cx - mid, my, cx - mid, y2 - 6, cx - 15, y2)
            c.lineTo(cx + 15, y2)
            c.bezierCurveTo(cx + mid, y2 - 6, cx + mid, my, cx + mid, my)
            c.bezierCurveTo(cx + mid, my, cx + mid, edge, cx + a, edge - 2)
            c.closePath()
            c.fill()
        }
    }

    Rectangle {
        id: blob
        x: (d.width - width) / 2; y: d.blobY
        width: d.blobW; height: d.blobH
        radius: Math.min(34, height / 2)
        color: d.tint; clip: true
        visible: d.p > 0
        opacity: d.water ? 1 : d.p
        Item {
            id: inner
            x: (blob.width - width) / 2
            width: d.cardWidth; height: blob.height
            opacity: d.clamp((d.p - 0.78) * 4.5)
        }
    }
}
