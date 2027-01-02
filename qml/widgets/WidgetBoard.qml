import Quickshell
import QtQuick
import QtQuick.Effects
import qs.qml.core

// поле з віджетами: на столі, на замку і в редакторі
Item {
    id: b
    property var cfg
    property var s
    property var h
    property var list: []
    property bool edit: false
    property bool live: true
    property string sel: ""
    property bool moving: false
    property bool held: false       // віджет притиснуто мишею
    property rect bin               // куди тягнути, щоб прибрати
    property bool binned: false     // курсор уже над цим місцем
    property real guideX: -1
    property real guideY: -1
    property string wants: ""      // віджет, якому потрібна клавіатура
    property var hot: []        // елементи, що приймають кліки поза редактором
    property bool frosted: false    // під віджетами шпалера столу: картки можуть бути скляні
    readonly property var items: WidgetKit.norm(list)
    signal commit(var list)
    signal asked()                  // подвійний клац: усі налаштування
    function find(id) { return items.find(o => o.id === id) }
    function patch(id, p) { commit(items.map(o => o.id === id ? Object.assign({}, o, p) : o)) }
    function remove(id) { const x = boxOf(id); if (x) x.leave(); else commit(items.filter(o => o.id !== id)) }
    function boxOf(id) { for (let i = 0; i < rep.count; i++) if (rep.itemAt(i)?.modelData === id) return rep.itemAt(i); return null }
    function under(x, y) { for (let i = rep.count - 1; i >= 0; i--) { const o = rep.itemAt(i); if (o && x >= o.x && y >= o.y && x < o.x + o.width && y < o.y + o.height) return o.d } return null }
    function track(x, on) { hot = hot.filter(o => o && o !== x).concat(on ? [x] : []) }

    // магніт: краї, центри й однакові проміжки
    function snap(box) {
        guideX = -1; guideY = -1
        const others = []
        for (let i = 0; i < rep.count; i++) { const o = rep.itemAt(i); if (o && o !== box) others.push(o) }
        const near = (pos, size, screen, a, z) => {
            let best = null
            const tries = [[screen / 2 - size / 2, screen / 2], [20, 20], [screen - 20 - size, screen - 20]]
            for (const o of others) tries.push([o[a], o[a]], [o[a] + o[z] - size, o[a] + o[z]], [o[a] + o[z] / 2 - size / 2, o[a] + o[z] / 2], [o[a] + o[z] + 20, o[a] + o[z] + 20], [o[a] - 20 - size, o[a] - 20])
            for (const t of tries) { const d = Math.abs(t[0] - pos); if (d < 10 && (!best || d < best[2])) best = [t[0], t[1], d] }
            return best
        }
        const gx = near(box.x, box.width, width, "x", "width"), gy = near(box.y, box.height, height, "y", "height")
        if (gx) { box.x = gx[0]; guideX = gx[1] }
        if (gy) { box.y = gy[0]; guideY = gy[1] }
    }

    // маленька розмита копія шпалери, одна на всі скляні картки
    Item {
        id: mist
        readonly property real shrink: 8
        width: b.width / shrink; height: b.height / shrink; visible: false; layer.enabled: b.frosted
        Image { id: raw; anchors.fill: parent; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 480; source: b.frosted ? Thumbs.url(b.cfg.wallpaper) : "" }
        MultiEffect { anchors.fill: parent; source: raw; autoPaddingEnabled: false; blurEnabled: true; blurMax: 16; blur: 1; saturation: 0.15 }
    }

    Repeater {
        id: rep
        // модель з id: зміна одного віджета не перебудовує решту
        model: ScriptModel { values: b.items.map(o => o.id) }
        Item {
            id: box
            required property string modelData
            required property int index
            readonly property var fresh: b.find(modelData)
            property var d: fresh
            property real k: 1
            property alias dir: face.dir
            Behavior on k { enabled: box.ready && !grip.pressed; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            readonly property bool picked: b.edit && b.sel === modelData
            readonly property bool clash: b.edit && !!d && WidgetKit.clash(d, b.items)
            onFreshChanged: if (fresh) { d = fresh; place() }
            function place() { x = d.x; y = d.y; k = d.k }
            function leave() { gone.start() }
            Component.onCompleted: { place(); sync(); ready = true; if (!b.s.booting) come.start() }
            // після заставки віджети з'являються по черзі
            Connections { target: b.s; ignoreUnknownSignals: true; function onBootingChanged() { if (b.s.booting) { come.stop(); box.opacity = 0; box.pop = 0.7 } else come.restart() } }
            Component.onDestruction: { b.track(box, false); if (b.wants === modelData) b.wants = "" }
            readonly property string type: d?.type ?? ""
            onTypeChanged: if (ready) sync()
            function sync() { b.track(box, WidgetKit.hot.indexOf(type) >= 0) }
            property bool ready: false
            width: face.width; height: face.height; z: picked ? 5 : 0
            Behavior on x { enabled: box.ready && !area.drag.active; NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
            Behavior on y { enabled: box.ready && !area.drag.active; NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
            opacity: 0
            property real pop: 0.7
            scale: pop * (area.drag.active ? b.binned ? 0.6 : 1.03 : 1)
            Behavior on scale { enabled: box.picked; NumberAnimation { duration: 160 * Load.k } }
            SequentialAnimation {
                id: come
                PauseAnimation { duration: b.edit ? 0 : 300 + box.index * 80 }
                ParallelAnimation {
                    NumberAnimation { target: box; property: "opacity"; to: 1; duration: 350 }
                    NumberAnimation { target: box; property: "pop"; to: 1; duration: 600; easing.type: Load.back }
                }
            }
            SequentialAnimation {
                id: gone
                ParallelAnimation {
                    NumberAnimation { target: box; property: "opacity"; to: 0; duration: 180 }
                    NumberAnimation { target: box; property: "pop"; to: 0.5; duration: 200; easing.type: Easing.InBack }
                }
                ScriptAction { script: b.commit(b.items.filter(o => o.id !== box.modelData)) }
            }
            readonly property bool wants: face.wants
            onWantsChanged: b.wants = wants ? modelData : b.wants === modelData ? "" : b.wants
            WidgetFace { id: face; cfg: b.cfg; s: b.s; h: b.h; d: box.d; k: box.k; live: b.live; frost: b.frosted ? mist : null; at: Qt.point(box.x, box.y); enabled: !b.edit && (!b.s.locked || box.type === "player" || box.type === "iosMusic") }

            // ── лише в редакторі ──
            Rectangle {
                anchors.fill: parent; anchors.margins: -5; visible: b.edit; color: "transparent"; radius: 26
                border { width: box.picked ? 3 : area.containsMouse || box.clash ? 2 : 1; color: box.clash ? "#ff6b61" : box.picked || area.containsMouse ? b.cfg.color1 : "#40ffffff" }
            }
            MouseArea {
                id: area
                anchors.fill: parent; enabled: b.edit; hoverEnabled: true; cursorShape: !b.edit ? Qt.ArrowCursor : drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressedChanged: b.held = pressed
                drag { target: box; threshold: 4; minimumX: 0; maximumX: b.width - box.width; minimumY: 0; maximumY: b.height - box.height }
                drag.onActiveChanged: b.moving = drag.active
                onPressed: b.sel = box.modelData
                onPositionChanged: m => {
                    if (!drag.active) return
                    // з Alt не липне
                    if (m.modifiers & Qt.AltModifier) { b.guideX = -1; b.guideY = -1 } else b.snap(box)
                    const p = mapToItem(b, m.x, m.y); b.binned = b.bin.width > 0 && p.x >= b.bin.x && p.y >= b.bin.y && p.x < b.bin.x + b.bin.width
                }
                onCanceled: { b.binned = false; b.guideX = -1; b.guideY = -1 }
                onDoubleClicked: b.asked()
                onReleased: {
                    b.guideX = -1; b.guideY = -1
                    if (b.binned) { b.binned = false; b.sel = ""; Sfx.pick(); b.remove(box.modelData); return }
                    const nx = Math.round(box.x), ny = Math.round(box.y)
                    if (nx !== box.d.x || ny !== box.d.y) b.patch(box.modelData, { x: nx, y: ny })
                }
                onWheel: e => b.resize(box.modelData, box.d.k + (e.angleDelta.y > 0 ? 0.05 : -0.05))
            }
            HoverHandler { id: near; enabled: b.edit; margin: 14 }
            // мінус: прибрати
            Rectangle {
                visible: b.edit && (box.picked || near.hovered) && !area.drag.active; x: Math.max(-13, 4 - box.x); y: Math.max(-13, 4 - box.y); width: 28; height: 28; radius: 14; color: xm.containsMouse ? "#d9485f" : "#3a3a3c"; border { width: 1; color: "#80ffffff" }
                scale: xm.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 160 * Load.k } }
                Rectangle { anchors.centerIn: parent; width: 12; height: 2.5; radius: 1.25; color: "#ffffff" }
                MouseArea { id: xm; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; onClicked: { Sfx.pick(); const id = box.modelData; if (b.sel === id) b.sel = ""; b.remove(id) } }
            }
            // куток для зміни розміру
            Rectangle {
                visible: box.picked; x: parent.width - 11; y: parent.height - 11; width: 24; height: 24; radius: 12; color: b.cfg.color1; border { width: 3; color: Theme.bg }
                scale: grip.pressed ? 1.25 : grip.containsMouse ? 1.15 : 1; Behavior on scale { NumberAnimation { duration: 160 * Load.k } }
                Rectangle { visible: grip.pressed; x: 30; y: 0; width: 54; height: 24; radius: 12; color: "#000000"; Text { anchors.centerIn: parent; text: Math.round(box.k * 100) + "%"; color: "#ffffff"; font { pixelSize: 12; bold: true } } }
                MouseArea {
                    id: grip
                    anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.SizeFDiagCursor; preventStealing: true
                    onPositionChanged: e => { if (!pressed) return
                        const p = mapToItem(box, e.x, e.y)
                        box.k = b.fit(box.d, Math.max(p.x / face.look[2], p.y / face.look[3])) }
                    onReleased: if (box.k !== box.d.k) b.patch(box.modelData, { k: box.k })
                }
            }
        }
    }
    function fit(o, k) { const l = WidgetKit.look(o.type, o.look); return Math.round(Math.max(0.5, Math.min(2.5, k, (width - o.x) / l[2], (height - o.y) / l[3])) * 20) / 20 }
    // росте від середини; біля краю відсувається, а не впирається
    function resize(id, k) {
        const o = find(id); if (!o) return
        const l = WidgetKit.look(o.type, o.look), n = Math.min(Math.round(Math.max(0.5, Math.min(2.5, k)) * 20) / 20, width / l[2], height / l[3])
        if (n === o.k) return
        const at = (pos, size, full) => Math.round(Math.max(0, Math.min(full - size * n, pos + size * (o.k - n) / 2)))
        patch(id, { k: n, x: at(o.x, l[2], width), y: at(o.y, l[3], height) })
    }
    Rectangle { visible: b.guideX >= 0; x: b.guideX; width: 1; height: b.height; color: b.cfg.color1 }
    Rectangle { visible: b.guideY >= 0; y: b.guideY; height: 1; width: b.width; color: b.cfg.color1 }
}
