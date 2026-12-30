import QtQuick

Item {
    id: v
    property var pip
    property string shot
    readonly property int cells: 11
    readonly property real ratio: still.status === Image.Ready ? still.sourceSize.width / Math.max(1, width) : 1
    property point at: Qt.point(width / 2, height / 2)      // де курсор
    property string now: "#000000"
    property bool seen: false                               // колір уже прочитано
    function begin() { seen = false; at = Qt.point(width / 2, height / 2); forceActiveFocus() }
    function move(x, y) { at = Qt.point(Math.max(0, Math.min(width - 1, x)), Math.max(0, Math.min(height - 1, y))) }
    onAtChanged: lens.requestPaint()
    onShotChanged: if (shot) lens.loadImage(shot)
    readonly property var kinds: ["hex", "rgb", "hsl"]
    function turn(k) { pip.kind = k; pip.keep() }

    Keys.onPressed: e => {
        const n = (e.modifiers & Qt.ShiftModifier ? 10 : 1) / ratio
        e.accepted = true
        if (e.key === Qt.Key_Escape) pip.up = false
        else if (e.key === Qt.Key_Left) move(at.x - n, at.y)
        else if (e.key === Qt.Key_Right) move(at.x + n, at.y)
        else if (e.key === Qt.Key_Up) move(at.x, at.y - n)
        else if (e.key === Qt.Key_Down) move(at.x, at.y + n)
        else if (e.key === Qt.Key_Tab) turn(kinds[(kinds.indexOf(pip.kind) + 1) % 3])
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (seen) pip.take(now) }
        else e.accepted = false
    }
    Image { id: still; anchors.fill: parent; cache: false; source: v.shot; smooth: false }
    MouseArea {
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.BlankCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: e => v.move(e.x, e.y)
        onClicked: e => { if (e.button === Qt.RightButton) v.pip.up = false; else if (v.seen) v.pip.take(v.now) }
    }

    // ── лупа ──
    Item {
        id: glass; z: 1
        readonly property int size: 154
        // біля країв переїжджає на інший бік, щоб лишатись на екрані
        readonly property bool toLeft: v.at.x + 30 + size > v.width
        readonly property bool high: v.at.y + 30 + size + 50 > v.height
        width: size; height: size
        x: v.at.x + (toLeft ? -size - 24 : 24); y: v.at.y + (high ? -size - 24 : 24)
        Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        Canvas {
            id: lens
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onImageLoaded: requestPaint()
            onPaint: {
                const c = getContext("2d"), n = v.cells, s = width / n, half = (n - 1) / 2
                c.reset()
                if (!v.shot || !isImageLoaded(v.shot)) return
                const px = Math.floor(v.at.x * v.ratio), py = Math.floor(v.at.y * v.ratio), W = still.sourceSize.width, H = still.sourceSize.height
                const x0 = Math.max(0, px - half), y0 = Math.max(0, py - half), w = Math.min(W, px + half + 1) - x0, h = Math.min(H, py + half + 1) - y0
                if (w < 1 || h < 1) return
                c.drawImage(v.shot, x0, y0, w, h, 0, 0, w, h)
                const d = c.getImageData(0, 0, w, h).data
                c.reset()
                c.beginPath(); c.arc(width / 2, height / 2, width / 2 - 2, 0, Math.PI * 2); c.clip()
                c.fillStyle = "#000000"; c.fillRect(0, 0, width, height)
                const hex = i => "#" + [d[i], d[i + 1], d[i + 2]].map(q => q.toString(16).padStart(2, "0")).join("")
                for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
                    c.fillStyle = hex((j * w + i) * 4)
                    c.fillRect((x0 + i - px + half) * s, (y0 + j - py + half) * s, s + 0.5, s + 0.5)
                }
                v.now = hex(((py - y0) * w + px - x0) * 4); v.seen = true
            }
        }
        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 5; color: v.now } }
        Rectangle { anchors.fill: parent; anchors.margins: -1; radius: width / 2; color: "transparent"; border { width: 1.5; color: "#ffffff" } }
        Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 3; color: "transparent"; border { width: 2; color: Qt.color(v.now).hslLightness > 0.55 ? "#000000" : "#ffffff" } }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; y: glass.size + 8; width: tag.implicitWidth + 24; height: 30; radius: 15; color: "#f2000000"; border { width: 1; color: "#26ffffff" }
            Text { id: tag; anchors.centerIn: parent; text: v.pip.code(v.now); color: "#ffffff"; font { pixelSize: 13; bold: true } }
        }
    }
    // точка, де курсор
    Rectangle { x: v.at.x - 4; y: v.at.y - 4; width: 9; height: 9; radius: 4.5; color: "transparent"; border { width: 1.5; color: "#ffffff" }
        Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 5.5; color: "transparent"; border { width: 1; color: "#80000000" } } }

    // ── вигляд коду й останні кольори ──
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: v.pip.up ? parent.height - 96 : parent.height + 20
        Behavior on y { NumberAnimation { duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        width: line.width + 20; height: 64; radius: 32; color: "#f2000000"; border { width: 1; color: "#26ffffff" }
        MouseArea { anchors.fill: parent; hoverEnabled: true }
        Row {
            id: line
            x: 10; height: parent.height; spacing: 8
            Repeater {
                model: v.kinds
                CapKey { required property string modelData; anchors.verticalCenter: parent.verticalCenter; big: true; cfg: v.pip.cfg; label: modelData.toUpperCase(); ring: v.pip.kind === modelData; onClicked: v.turn(modelData) }
            }
            Rectangle { visible: v.pip.recent.length > 0; width: 1; height: 28; anchors.verticalCenter: parent.verticalCenter; color: "#33ffffff" }
            Repeater {
                model: v.pip.recent
                Rectangle {
                    id: old
                    required property string modelData
                    anchors.verticalCenter: parent.verticalCenter; width: om.containsMouse ? 38 : 32; height: width; radius: width / 2; color: modelData; border { width: 2; color: om.containsMouse ? "#ffffff" : "#4dffffff" }
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: v.pip.take(old.modelData) }
                }
            }
            CapKey { anchors.verticalCenter: parent.verticalCenter; big: true; cfg: v.pip.cfg; label: "✕"; onClicked: v.pip.up = false }
        }
    }
}
