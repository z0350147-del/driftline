import QtQuick

// дві картинки й шейдер між ними. Нову показуємо, лише коли вона вже завантажена
Item {
    id: fx
    property string source
    property string kind: "fade"
    property int ms: 900
    property point origin: Qt.point(0.5, 0.5)
    property color accent: "#ffffff"
    property bool flip: false
    property bool busy: false
    property real p: 0
    readonly property var modes: ["fade", "zoom", "circle", "curtain", "slide", "rise", "tide", "ripple", "smoke", "blinds", "mosaic", "glass", "swirl", "glow"]
    property string playing: "fade"
    readonly property Image front: flip ? two : one
    readonly property Image back: flip ? one : two
    clip: true

    onSourceChanged: change()
    onWidthChanged: if (width > 0 && String(front.source) === "") change()
    function change() {
        if (width <= 0 || !source) return
        if (busy) land()
        if (String(front.source) === "") { front.source = source; return }
        if (String(front.source) === String(Qt.resolvedUrl(source))) { back.source = ""; return }
        back.source = source
        check(back)
    }
    function check(img) {
        if (img !== back || busy || img.status !== Image.Ready) return
        playing = kind === "random" ? modes[Math.floor(Math.random() * modes.length)] : kind
        eff.seed = Math.random() * 6; p = 0; busy = true; go.restart()
    }
    function land() { go.stop(); if (!busy) return; const old = front; flip = !flip; busy = false; p = 0; old.source = "" }
    NumberAnimation { id: go; target: fx; property: "p"; from: 0; to: 1; duration: fx.ms; easing.type: Easing.InOutCubic; onFinished: fx.land() }

    component Pic: Image {
        anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; cache: false
        sourceSize: Qt.size(Math.max(1, fx.width), Math.max(1, fx.height))
        layer.enabled: fx.busy
    }
    Pic { id: one; visible: !fx.busy && !fx.flip; onStatusChanged: fx.check(one) }
    Pic { id: two; visible: !fx.busy && fx.flip; onStatusChanged: fx.check(two) }
    ShaderEffect {
        id: eff
        anchors.fill: parent; visible: fx.busy
        property var a: fx.front
        property var b: fx.back
        property real p: fx.p
        property real mode: Math.max(0, fx.modes.indexOf(fx.playing))
        property real seed: 0
        property size res: Qt.size(width, height)
        property point origin: fx.origin
        property color accent: fx.accent
        fragmentShader: "../../shaders/wall.frag.qsb"
    }
}
