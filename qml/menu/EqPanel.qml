import QtQuick
import qs.qml.core

Item {
    id: ep
    property var cfg
    property var s
    readonly property var eq: s.eq
    readonly property var labels: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presets: [
        ["Рівно", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]], ["Бас", [7, 8, 6, 3, 0, 0, 0, 0, 0, 0]],
        ["Верхи", [0, 0, 0, 0, 0, 1, 2, 4, 5, 5]], ["Вокал", [-2, -2, -1, 1, 3, 4, 3, 1, 0, -1]],
        ["Поп", [-1, 0, 2, 3, 4, 3, 1, 0, -1, -1]], ["Рок", [4, 3, 2, 0, -1, 0, 2, 3, 4, 4]],
        ["Джаз", [3, 2, 1, 2, -1, -1, 0, 1, 2, 3]], ["Класика", [3, 3, 2, 1, 0, 0, 0, 1, 2, 3]]
    ]

    function choose(name, g) {
        ep.eq.set(g)
        ep.s.save("eqPreset", name)
        ep.s.save("eqGains", g.slice())
    }

    component Btn: Rectangle {
        id: btn
        property string label
        property bool on: false
        signal clicked()
        height: 34; radius: on ? 11 : 17
        color: on ? ep.cfg.color1 : a.containsMouse ? Theme.fade(0.16) : Theme.fade(0.07)
        scale: a.pressed ? 0.92 : 1
        Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
        T { anchors.centerIn: parent; text: btn.label; color: btn.on ? Theme.bg : Theme.text }
        MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); btn.clicked() } }
    }

    // крива поверх живого спектра
    Rectangle {
        id: graph
        width: ep.width; height: 254; radius: 22; color: Theme.fade(0.05); clip: true
        property var cur: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        property int active: -1
        readonly property real half: (height - 70) / 2
        readonly property real mid: 24 + half
        function px(i) { return (i + 0.5) * width / 10 }
        function py(v) { return mid - v / 12 * half }

        Visualizer {
            x: 14; y: 60; width: graph.width - 28; height: graph.height - 86; opacity: 0.16
            cfg: ep.cfg; levels: ep.s.levels; playing: !!ep.s.player?.isPlaying
        }
        FrameAnimation {
            running: ep.visible
            onTriggered: {
                let changed = false
                for (let i = 0; i < 10; i++) {
                    const d = ep.eq.gains[i] - graph.cur[i]
                    if (Math.abs(d) > 0.01) { graph.cur[i] += d * (1 - Math.exp(-frameTime * 16)); changed = true }
                }
                if (changed) curve.requestPaint()
            }
        }
        Canvas {
            id: curve
            anchors.fill: parent
            property color tint: ep.cfg.color1
            property color ink: Theme.text
            onTintChanged: requestPaint()
            onInkChanged: requestPaint()
            onVisibleChanged: requestPaint()
            onPaint: {
                const c = getContext("2d")
                c.reset()
                c.strokeStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.09)
                c.lineWidth = 1
                for (const v of [12, 0, -12]) { c.beginPath(); c.moveTo(14, graph.py(v)); c.lineTo(width - 14, graph.py(v)); c.stroke() }
                const pts = graph.cur.map((v, i) => [graph.px(i), graph.py(v)])
                const all = [[0, pts[0][1]]].concat(pts, [[width, pts[9][1]]])
                const line = () => {
                    c.moveTo(all[0][0], all[0][1])
                    for (let i = 1; i < all.length; i++) {
                        const a = all[i - 1], b = all[i], m = (a[0] + b[0]) / 2
                        c.bezierCurveTo(m, a[1], m, b[1], b[0], b[1])
                    }
                }
                c.fillStyle = tint
                c.globalAlpha = 0.14
                c.beginPath(); line(); c.lineTo(width, graph.mid); c.lineTo(0, graph.mid); c.fill()
                c.globalAlpha = 1; c.strokeStyle = tint; c.lineWidth = 3
                c.beginPath(); line(); c.stroke()
            }
        }
        Repeater {
            model: 10
            Item {
                id: band
                required property int index
                readonly property bool hot: graph.active === index || (pad.containsMouse && Math.floor(pad.mouseX / graph.width * 10) === index)
                readonly property real value: ep.eq.gains[index]
                x: graph.px(index); height: graph.height
                Rectangle {
                    x: -width / 2; width: band.hot ? 20 : 13; height: width; radius: width / 2
                    y: graph.py(band.value) - height / 2
                    color: ep.cfg.color1; border { width: 3; color: Theme.bg }
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on y { enabled: graph.active < 0; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                }
                T {
                    x: -width / 2; y: Math.max(4, graph.py(band.value) - 30)
                    text: (band.value > 0 ? "+" : "") + band.value.toFixed(1); font { pixelSize: 11; bold: true }
                    opacity: band.hot ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }
                T { x: -width / 2; y: graph.height - 22; text: ep.labels[band.index]; font.pixelSize: 11; opacity: band.hot ? 1 : 0.5 }
            }
        }
        MouseArea {
            id: pad
            anchors.fill: parent; hoverEnabled: true; preventStealing: true
            function at(x) { return Math.max(0, Math.min(9, Math.floor(x / width * 10))) }
            function put(i, v) {
                const g = ep.eq.gains.slice()
                g[i] = Math.round(Math.max(-12, Math.min(12, v)) * 2) / 2
                if (g[i] !== ep.eq.gains[i]) Sfx.slide((g[i] + 12) / 24, false)
                ep.eq.set(g)
            }
            function commit() { ep.s.save("eqPreset", ""); ep.s.save("eqGains", ep.eq.gains.slice()) }
            onPressed: e => { graph.active = at(e.x); put(graph.active, (graph.mid - e.y) / graph.half * 12) }
            onPositionChanged: e => { if (pressed) put(graph.active, (graph.mid - e.y) / graph.half * 12) }
            onReleased: { graph.active = -1; commit() }
            onCanceled: graph.active = -1
            onDoubleClicked: e => { put(at(e.x), 0); commit() }
            onWheel: e => { const i = at(e.x); put(i, ep.eq.gains[i] + (e.angleDelta.y > 0 ? 0.5 : -0.5)); commit() }
        }
    }

    // сила басу: окремо від кривої
    Rectangle {
        y: 262; width: ep.width; height: 38; radius: 19; color: Theme.fade(0.05)
        T { x: 16; anchors.verticalCenter: parent.verticalCenter; text: L.t("Сила басу"); font.bold: true }
        Slide {
            cfg: ep.cfg; x: 110; width: parent.width - 190; anchors.verticalCenter: parent.verticalCenter
            value: ep.eq.bass / 12
            onMoved: v => ep.s.save("eqBass", Math.round(v * 24) / 2)
        }
        T { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "+" + ep.eq.bass.toFixed(1) }
    }

    Grid {
        y: 308; columns: 4; spacing: 7
        Repeater {
            model: ep.presets
            Btn {
                required property var modelData
                width: (ep.width - 21) / 4; label: L.t(modelData[0]); on: ep.cfg.eqPreset === modelData[0]
                onClicked: ep.choose(modelData[0], modelData[1])
            }
        }
    }
    T { anchors.centerIn: graph; visible: ep.eq.failed; text: L.t("Еквалайзер не запустився, дивись термінал") }
}
