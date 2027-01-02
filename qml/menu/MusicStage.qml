import Quickshell.Widgets
import QtQuick
import qs.qml.core

Item {
    id: m
    property var cfg
    property var s
    signal back()
    readonly property var p: s.player
    readonly property bool playing: !!p?.isPlaying
    readonly property var tabs: [["eq", L.t("Еквалайзер")], ["sound", L.t("Звук")], ["text", L.t("Текст")]]
    readonly property int tabIndex: Math.max(0, tabs.findIndex(t => t[0] === s.stageTab))
    width: 880; height: 440
    onVisibleChanged: if (visible) intro.restart()
    ParallelAnimation {
        id: intro
        NumberAnimation { target: left; property: "x"; from: -50; to: 0; duration: m.cfg.animationMs * Load.k; easing.type: Load.back }
        NumberAnimation { target: right; property: "x"; from: 372; to: 322; duration: m.cfg.animationMs * Load.k; easing.type: Load.back }
        NumberAnimation { target: m; property: "opacity"; from: 0; to: 1; duration: 300 }
    }

    component Round: Rectangle {
        id: rb
        property string icon
        property bool on: false
        signal clicked()
        width: 40; height: 40; radius: on ? 16 : 20
        color: on ? m.cfg.color1 : h.containsMouse ? Theme.fade(0.18) : Theme.fade(0.08)
        scale: h.pressed ? 0.88 : h.containsMouse ? 1.08 : 1
        Behavior on radius { NumberAnimation { duration: 250 * Load.k } }
        Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
        Behavior on color { ColorAnimation { duration: 180 * Load.k } }
        Icon { anchors.centerIn: parent; name: rb.icon; tint: rb.on ? Theme.bg : Theme.text }
        MouseArea { id: h; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); rb.clicked() } }
    }
    component Page: Item {
        id: pg
        property int number
        y: 52; width: 558; height: 388
        opacity: m.tabIndex === number ? 1 : 0
        visible: opacity > 0
        enabled: m.tabIndex === number
        transform: Translate {
            x: (pg.number - m.tabIndex) * 40
            Behavior on x { NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
    }

    // ── ліва картка: обкладинка, кільце часу і спектр ──
    Card {
        id: left
        cfg: m.cfg; width: 310; height: 440

        Canvas {
            id: ring
            x: 20; y: 24; width: 270; height: 270
            property var cur: new Array(48).fill(0)
            property bool moving: false
            property real seek: -1
            readonly property real progress: seek >= 0 ? seek : m.p && m.p.length > 0 ? Math.max(0, Math.min(1, m.p.position / m.p.length)) : 0
            property color tint: m.cfg.color1
            onTintChanged: requestPaint()
            onProgressChanged: requestPaint()
            FrameAnimation {
                running: m.visible && (m.playing || ring.moving)
                onTriggered: {
                    let max = 0
                    for (let i = 0; i < 48; i++) {
                        const k = i < 24 ? i : 47 - i
                        const t = m.playing ? (m.s.levels[k + 2] || 0) / 100 : 0
                        const speed = (t > ring.cur[i] ? 26 : 7) * (1 - m.cfg.vizSmooth * 0.7)
                        ring.cur[i] += (t - ring.cur[i]) * (1 - Math.exp(-frameTime * speed))
                        max = Math.max(max, ring.cur[i])
                    }
                    ring.moving = max > 0.005
                    ring.requestPaint()
                }
            }
            Connections { target: m; function onPlayingChanged() { ring.moving = true } }
            onPaint: {
                const c = getContext("2d")
                c.reset()
                const o = 135, start = -Math.PI / 2, full = Math.PI * 2
                c.lineCap = "round"
                c.strokeStyle = tint
                c.lineWidth = 4
                for (let i = 0; i < 48; i++) {
                    const a = start + (i + 0.5) / 48 * full
                    const r1 = 106, r2 = r1 + 1 + cur[i] * 25
                    c.globalAlpha = 0.3 + 0.7 * Math.min(1, cur[i] * 1.8)
                    c.beginPath()
                    c.moveTo(o + Math.cos(a) * r1, o + Math.sin(a) * r1)
                    c.lineTo(o + Math.cos(a) * r2, o + Math.sin(a) * r2)
                    c.stroke()
                }
                c.globalAlpha = 0.18; c.lineWidth = 5
                c.beginPath(); c.arc(o, o, 94, 0, full); c.stroke()
                c.globalAlpha = 1
                const end = start + progress * full
                if (progress > 0) { c.beginPath(); c.arc(o, o, 94, start, end); c.stroke() }
                c.fillStyle = tint
                c.beginPath(); c.arc(o + Math.cos(end) * 94, o + Math.sin(end) * 94, seek >= 0 ? 9 : 6, 0, full); c.fill()
            }
            MouseArea {
                anchors.fill: parent; preventStealing: true
                function frac(e) { return ((Math.atan2(e.y - 135, e.x - 135) / (2 * Math.PI)) + 1.25) % 1 }
                onPressed: e => {
                    const r = Math.hypot(e.x - 135, e.y - 135)
                    if (r < 84 || r > 106 || !m.p?.canSeek) { e.accepted = false; return }
                    ring.seek = frac(e); Sfx.slide(ring.seek, true)
                }
                onPositionChanged: e => { if (ring.seek >= 0) { ring.seek = frac(e); Sfx.slide(ring.seek, false) } }
                onReleased: { if (ring.seek >= 0 && m.p) m.p.position = ring.seek * m.p.length; ring.seek = -1 }
                onCanceled: ring.seek = -1
            }
        }
        ClippingRectangle {
            x: 71; y: 75; width: 168; height: 168; radius: 84; color: Theme.fade(0.1)
            scale: m.playing ? 1 : 0.94
            Behavior on scale { NumberAnimation { duration: 500 * Load.k; easing.type: Load.back } }
            Image {
                anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: m.p?.trackArtUrl ?? ""
                RotationAnimation on rotation { from: 0; to: 360; duration: 16000; loops: Animation.Infinite; running: m.visible; paused: running && !m.playing }
            }
        }

        T { x: 16; y: 304; width: 278; horizontalAlignment: Text.AlignHCenter; text: Song.title(m.p) || L.t("Нічого не грає"); font { pixelSize: 17; bold: true } }
        T { x: 16; y: 328; width: 278; horizontalAlignment: Text.AlignHCenter; text: Song.artist(m.p); opacity: 0.65 }
        T { x: 16; y: 348; width: 278; horizontalAlignment: Text.AlignHCenter; text: m.s.clockText(m.p?.position ?? 0) + " / " + m.s.clockText(m.p?.length ?? 0); font.pixelSize: 11; opacity: 0.5 }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 378; spacing: 10
            Round { icon: "prev"; onClicked: m.p?.previous() }
            Round { on: true; width: 76; icon: m.playing ? "pause" : "play"; onClicked: m.p?.togglePlaying() }
            Round { icon: "next"; onClicked: m.p?.next() }
        }
    }

    // ── права частина: три режими ──
    Item {
        id: right
        x: 322; width: 558; height: 440

        Rectangle {
            width: 396; height: 40; radius: 20; color: Theme.fade(0.06)
            Rectangle {
                x: 3 + m.tabIndex * 130; y: 3; width: 130; height: 34; radius: 17; color: m.cfg.color1
                Behavior on x { NumberAnimation { duration: m.cfg.animationMs * Load.k; easing.type: Load.back } }
            }
            Repeater {
                model: m.tabs
                Item {
                    id: tabItem
                    required property var modelData
                    required property int index
                    x: 3 + index * 130; width: 130; height: 40
                    T { anchors.centerIn: parent; text: tabItem.modelData[1]; font.bold: m.tabIndex === tabItem.index; color: m.tabIndex === tabItem.index ? Theme.bg : Theme.text }
                    MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); m.s.stageTab = tabItem.modelData[0] } }
                }
            }
        }
        Rectangle {
            anchors.right: parent.right; width: 90; height: 40; radius: 20
            color: Theme.fade(bm.containsMouse ? 0.18 : 0.08)
            T { anchors.centerIn: parent; text: L.t("Назад") }
            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); m.back() } }
        }

        Page { number: 0; EqPanel { anchors.fill: parent; cfg: m.cfg; s: m.s } }
        Page { number: 1; SoundPanel { anchors.fill: parent; cfg: m.cfg; s: m.s } }
        Page { number: 2; LyricsPanel { anchors.fill: parent; cfg: m.cfg; s: m.s } }
    }
}
