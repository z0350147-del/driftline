import QtQuick
import Quickshell.Widgets
import qs.qml.core

// знімок або запис: виділення, вікно чи весь екран, поруч панель із діями
Item {
    id: v
    property var cfg
    property string shot            // застиглий екран (для фото)
    property real ratio: 1          // скільки точок картинки в одній точці екрана
    property var wins: []           // [{x, y, w, h, name}], верхні першими
    property bool video: false
    property string kind: "area"    // area, window, screen
    property string quick           // "text": дія одразу після виділення
    property bool shown: false
    property bool picked: false     // виділення готове, видно дії
    property bool dragging: false
    property rect sel: Qt.rect(0, 0, 0, 0)
    property int wait: 0            // затримка, с
    signal take(string action, rect area)
    signal changed(string key, var value)
    signal cancelled()
    readonly property color hue: cfg.color1
    readonly property bool busy: fly.running || flash.running

    function begin(isVideo, fast) {
        video = isVideo; quick = fast; picked = false; dragging = false; wait = 0; plane.opacity = 1; ghost.visible = false; flashBox.opacity = 0
        kind = "area"; put(Qt.rect(width / 2, height / 2, 0, 0), false); shown = true; forceActiveFocus()
    }
    function put(r, soft) { box.soft = soft; sel = r }
    function setKind(k) { kind = k; picked = k === "screen"; put(k === "screen" ? Qt.rect(0, 0, width, height) : Qt.rect(width / 2, height / 2, 0, 0), true) }
    function under(x, y) { return wins.find(w => x >= w.x && y >= w.y && x < w.x + w.w && y < w.y + w.h) ?? null }
    function hover(x, y) { const w = under(x, y); if (w) put(Qt.rect(w.x, w.y, w.w, w.h), true) }
    function confirm() { picked = true; if (quick) go(quick) }
    function go(action) {
        if (busy || !shown) return
        const r = sel.width > 4 && sel.height > 4 ? sel : Qt.rect(0, 0, width, height)
        if (sel !== r) put(r, false)
        const a = Qt.rect(Math.round(r.x), Math.round(r.y), Math.round(r.width), Math.round(r.height))
        if (action === "record" || action === "edit" || action === "text" || wait > 0) { take(action, a); shown = false; return }
        flash.act = action; flash.start()
        take(action, a)
    }
    function nudge(dx, dy, grow) {
        if (!picked) return
        const r = sel
        put(grow ? Qt.rect(r.x, r.y, Math.max(10, Math.min(width - r.x, r.width + dx)), Math.max(10, Math.min(height - r.y, r.height + dy)))
                 : Qt.rect(Math.max(0, Math.min(width - r.width, r.x + dx)), Math.max(0, Math.min(height - r.height, r.y + dy)), r.width, r.height), false)
    }
    Keys.onPressed: e => {
        const step = e.modifiers & Qt.ShiftModifier ? 10 : 1, grow = !!(e.modifiers & Qt.ControlModifier), c = e.nativeScanCode
        e.accepted = true
        if (e.key === Qt.Key_Escape) { if (picked && kind === "area" && !quick) { picked = false; put(Qt.rect(sel.x + sel.width / 2, sel.y + sel.height / 2, 0, 0), true) } else cancelled() }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Print) go(video ? "record" : "save")
        else if (grow && (e.key === Qt.Key_C || c === 54)) { if (!video) go("copy") }
        else if (e.key === Qt.Key_Tab) video = !video
        else if (e.key === Qt.Key_1) setKind("area")
        else if (e.key === Qt.Key_2) setKind("window")
        else if (e.key === Qt.Key_3) setKind("screen")
        else if (e.key === Qt.Key_Left) nudge(-step, 0, grow)
        else if (e.key === Qt.Key_Right) nudge(step, 0, grow)
        else if (e.key === Qt.Key_Up) nudge(0, -step, grow)
        else if (e.key === Qt.Key_Down) nudge(0, step, grow)
        else if (!video && (e.key === Qt.Key_E || c === 26)) go("edit")
        else if (!video && (e.key === Qt.Key_T || c === 28)) go("text")
        else e.accepted = false
    }

    Item {
        id: plane
        anchors.fill: parent
        // застиглий екран: можна ловити меню й підказки, вони вже нікуди не дінуться
        Image { id: still; anchors.fill: parent; cache: false; source: v.shot; visible: !v.video; smooth: false }

        // ── затемнення навколо ──
        property real dim: v.shown ? 0.52 : 0
        Behavior on dim { NumberAnimation { duration: 240 * Load.k; easing.type: Easing.OutCubic } }
        Rectangle { color: "#000000"; opacity: plane.dim; width: parent.width; height: Math.max(0, box.y) }
        Rectangle { color: "#000000"; opacity: plane.dim; y: box.y + box.height; width: parent.width; height: Math.max(0, parent.height - y) }
        Rectangle { color: "#000000"; opacity: plane.dim; y: box.y; width: Math.max(0, box.x); height: box.height }
        Rectangle { color: "#000000"; opacity: plane.dim; x: box.x + box.width; y: box.y; width: Math.max(0, parent.width - x); height: box.height }

        MouseArea {
            id: field
            anchors.fill: parent; hoverEnabled: true; enabled: v.shown && !v.busy
            cursorShape: v.kind === "area" ? Qt.CrossCursor : Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property point from
            onPressed: e => {
                v.forceActiveFocus()
                if (e.button === Qt.RightButton) { v.cancelled(); return }
                from = Qt.point(e.x, e.y)
            }
            onPositionChanged: e => {
                if (v.kind === "window" && !v.picked && !pressed) { v.hover(e.x, e.y); return }
                if (!(pressedButtons & Qt.LeftButton)) return
                if (!v.dragging && Math.abs(e.x - from.x) + Math.abs(e.y - from.y) < 6) return
                v.dragging = true; v.picked = false; v.kind = "area"
                const x = Math.max(0, Math.min(width, e.x)), y = Math.max(0, Math.min(height, e.y))
                v.put(Qt.rect(Math.min(from.x, x), Math.min(from.y, y), Math.abs(x - from.x), Math.abs(y - from.y)), false)
            }
            onReleased: e => {
                if (e.button !== Qt.LeftButton) return
                if (v.dragging) { v.dragging = false; if (v.sel.width > 6 && v.sel.height > 6) v.confirm(); return }
                if (v.kind === "screen") return
                // простий клац вибирає вікно під курсором
                const w = v.under(e.x, e.y)
                if (w) { v.put(Qt.rect(w.x, w.y, w.w, w.h), true); v.confirm() }
            }
        }

        // ── рамка ──
        Item {
            id: box
            property bool soft: false
            x: v.sel.x; y: v.sel.y; width: v.sel.width; height: v.sel.height
            Behavior on x { enabled: box.soft; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: box.soft; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: box.soft; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            Behavior on height { enabled: box.soft; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            visible: v.shown && width > 1 && height > 1
            Rectangle { anchors.fill: parent; anchors.margins: v.kind === "screen" ? 0 : -2; color: "transparent"; radius: v.kind === "screen" ? 0 : 4; border { width: v.kind === "screen" ? 4 : 2; color: v.hue } }
            // пересунути готове виділення
            MouseArea {
                anchors.fill: parent; enabled: v.picked && v.kind === "area" && !v.busy; cursorShape: Qt.SizeAllCursor; preventStealing: true
                property point from
                property rect was
                onPressed: e => { from = mapToItem(plane, e.x, e.y); was = v.sel }
                onPositionChanged: e => { const p = mapToItem(plane, e.x, e.y); v.put(Qt.rect(Math.max(0, Math.min(v.width - was.width, was.x + p.x - from.x)), Math.max(0, Math.min(v.height - was.height, was.y + p.y - from.y)), was.width, was.height), false) }
                onDoubleClicked: v.go(v.video ? "record" : "save")
            }
            // вісім ручок: [зліва, зверху, справа, знизу]
            Repeater {
                model: [[1, 1, 0, 0], [0, 1, 0, 0], [0, 1, 1, 0], [0, 0, 1, 0], [0, 0, 1, 1], [0, 0, 0, 1], [1, 0, 0, 1], [1, 0, 0, 0]]
                Rectangle {
                    id: hd
                    required property var modelData
                    required property int index
                    readonly property var m: modelData
                    width: 14; height: 14; radius: 7; color: "#ffffff"; border { width: 3; color: v.hue }
                    x: (m[0] ? 0 : m[2] ? box.width : box.width / 2) - 7; y: (m[1] ? 0 : m[3] ? box.height : box.height / 2) - 7
                    scale: v.picked && v.kind === "area" ? hm.containsMouse || hm.pressed ? 1.35 : 1 : 0; visible: scale > 0
                    Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } }
                    MouseArea {
                        id: hm
                        anchors.fill: parent; anchors.margins: -9; hoverEnabled: true; preventStealing: true
                        cursorShape: [Qt.SizeFDiagCursor, Qt.SizeVerCursor, Qt.SizeBDiagCursor, Qt.SizeHorCursor][hd.index % 4]
                        onPositionChanged: e => {
                            if (!pressed) return
                            const p = mapToItem(plane, e.x, e.y), m = hd.m, r = v.sel
                            let l = r.x, t = r.y, q = r.x + r.width, b = r.y + r.height
                            if (m[0]) l = Math.max(0, Math.min(q - 10, p.x)); if (m[1]) t = Math.max(0, Math.min(b - 10, p.y))
                            if (m[2]) q = Math.min(v.width, Math.max(l + 10, p.x)); if (m[3]) b = Math.min(v.height, Math.max(t + 10, p.y))
                            v.put(Qt.rect(l, t, q - l, b - t), false)
                        }
                    }
                }
            }
            // розмір
            Rectangle {
                visible: v.kind !== "screen"; x: 0; y: box.y > 40 ? -36 : 8; width: st.implicitWidth + 22; height: 28; radius: 14; color: "#e6000000"
                Text { id: st; anchors.centerIn: parent; text: Math.round(v.sel.width * v.ratio) + " × " + Math.round(v.sel.height * v.ratio); color: "#ffffff"; font { pixelSize: 12; bold: true } }
            }
        }

        // ── лупа біля курсора, поки тягнеш ──
        ClippingRectangle {
            readonly property real cx: field.mouseX
            readonly property real cy: field.mouseY
            x: cx + 150 > v.width ? cx - 144 : cx + 24; y: cy + 150 > v.height ? cy - 144 : cy + 24
            width: 120; height: 120; radius: 60; color: "#000000"; border { width: 3; color: v.hue }
            scale: v.dragging && !v.video ? 1 : 0.4; opacity: v.dragging && !v.video ? 1 : 0; visible: opacity > 0
            Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } } Behavior on opacity { NumberAnimation { duration: 160 * Load.k } }
            Image { cache: false; source: v.dragging && !v.video ? v.shot : ""; asynchronous: false; smooth: false; width: v.width * 5; height: v.height * 5; x: 60 - parent.cx * 5; y: 60 - parent.cy * 5 }
            Rectangle { x: 59; y: 46; width: 2; height: 28; color: v.hue } Rectangle { x: 46; y: 59; width: 28; height: 2; color: v.hue }
        }

        // ── підказка ──
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; y: v.shown && !v.picked && !v.dragging && !(v.kind === "window" && v.sel.width > 0) ? 70 : 40
            opacity: y > 69 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } Behavior on y { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
            width: ht.implicitWidth + 44; height: 46; radius: 23; color: "#e6000000"
            Text { id: ht; anchors.centerIn: parent; color: "#ffffff"; font { pixelSize: 15; bold: true }
                text: v.quick === "text" ? L.t("Обведи текст, який скопіювати") : v.kind === "window" ? L.t("Наведи на вікно й клацни") : L.t("Потягни, щоб виділити, або клацни вікно") }
        }
        // ── дії біля виділення ──
        Rectangle {
            id: acts
            readonly property bool can: v.shown && v.picked && !v.quick && !v.busy
            readonly property bool below: v.sel.y + v.sel.height + 70 < bar.y
            width: row.width + 16; height: 52; radius: 26; color: "#f2000000"; border { width: 1; color: "#26ffffff" }
            x: Math.max(12, Math.min(v.width - width - 12, v.sel.x + v.sel.width / 2 - width / 2))
            y: v.kind === "screen" ? bar.y - 66 : below ? v.sel.y + v.sel.height + 14 : v.sel.y > 80 ? v.sel.y - 66 : Math.min(bar.y - 66, v.sel.y + v.sel.height - 66)
            opacity: can ? 1 : 0; visible: opacity > 0; scale: can ? 1 : 0.8
            Behavior on opacity { NumberAnimation { duration: 180 * Load.k } } Behavior on scale { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
            MouseArea { anchors.fill: parent }
            Row {
                id: row
                x: 8; y: 8; spacing: 6
                Repeater {
                    model: v.video ? [["rec", L.t("Почати запис"), "record", "Enter"]] : [["check", L.t("Зберегти"), "save", "Enter"], ["copy", L.t("Копіювати"), "copy", "Ctrl + C"], ["pen", L.t("Малювати"), "edit", "E"], ["text", L.t("Текст"), "text", "T"]]
                    CapKey { required property var modelData; required property int index; cfg: v.cfg; icon: modelData[0]; label: modelData[1]; tip: modelData[3]; on: index === 0; red: modelData[2] === "record"; onClicked: v.go(modelData[2]) }
                }
            }
        }

        // ── нижня панель ──
        Rectangle {
            id: bar
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - (v.shown && !v.quick ? 96 : -20)
            Behavior on y { NumberAnimation { duration: 460 * Load.k; easing.type: Load.back; easing.overshoot: 1.1 } }
            opacity: v.dragging ? 0.25 : 1; Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
            width: tools.width + 20; height: 64; radius: 32; color: "#f2000000"; border { width: 1; color: "#26ffffff" }
            Behavior on width { NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } }
            clip: true
            MouseArea { anchors.fill: parent }
            Row {
                id: tools
                x: 10; y: 10; spacing: 8
                // фото або відео: плашка перетікає
                Rectangle {
                    width: 196; height: 44; radius: 22; color: "#1c1c1e"
                    Rectangle { x: v.video ? 98 : 4; y: 4; width: 94; height: 36; radius: 18; color: v.video ? "#ff453a" : v.hue; Behavior on x { NumberAnimation { duration: 340 * Load.k; easing.type: Load.back } } Behavior on color { ColorAnimation { duration: 240 * Load.k } } }
                    Repeater {
                        model: [L.t("Фото"), L.t("Відео")]
                        Item {
                            required property string modelData
                            required property int index
                            readonly property bool sel: v.video === (index === 1)
                            x: 4 + index * 94; y: 4; width: 94; height: 36
                            Row { anchors.centerIn: parent; spacing: 7
                                Icon { anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: index ? "video" : "shot"; tint: parent.parent.sel ? index ? "#ffffff" : Theme.bg : "#ffffff" }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: modelData; color: parent.parent.sel ? index ? "#ffffff" : Theme.bg : "#ffffff"; font { pixelSize: 13; bold: true } } }
                            MouseArea { anchors.fill: parent; onClicked: v.video = index === 1 }
                        }
                    }
                }
                Rectangle { width: 1; height: 28; y: 8; color: "#33ffffff" }
                Repeater {
                    model: [["area", L.t("Область"), "crop", "1"], ["window", L.t("Вікно"), "window", "2"], ["screen", L.t("Екран"), "desk", "3"]]
                    CapKey { required property var modelData; big: true; cfg: v.cfg; icon: modelData[2]; label: modelData[1]; tip: modelData[3]; ring: v.kind === modelData[0]; onClicked: v.setKind(modelData[0]) }
                }
                Rectangle { width: 1; height: 28; y: 8; color: "#33ffffff" }
                CapKey { big: true; cfg: v.cfg; icon: "timer"; label: v.wait ? v.wait + L.t(" с") : L.t("Одразу"); tip: L.t("Затримка"); ring: v.wait > 0; onClicked: v.wait = [0, 3, 5, 10][([0, 3, 5, 10].indexOf(v.wait) + 1) % 4] }
                CapKey { visible: v.video; big: true; cfg: v.cfg; icon: v.cfg.recSound === false ? "mute" : "volume"; tip: L.t("Звук системи"); ring: v.cfg.recSound !== false; onClicked: v.changed("recSound", v.cfg.recSound === false) }
                CapKey { visible: v.video; big: true; cfg: v.cfg; icon: "mic"; tip: L.t("Мікрофон"); ring: v.cfg.recMic === true; onClicked: v.changed("recMic", !v.cfg.recMic) }
                CapKey { visible: v.video; big: true; cfg: v.cfg; label: (v.cfg.recFps ?? 60) + L.t(" к/с"); tip: L.t("Плавність"); onClicked: v.changed("recFps", v.cfg.recFps === 30 ? 60 : 30) }
                Rectangle { width: 1; height: 28; y: 8; color: "#33ffffff" }
                // спуск
                Rectangle {
                    width: 44; height: 44; radius: 22; color: "transparent"; border { width: 3; color: "#ffffff" }
                    scale: sm.pressed ? 0.88 : sm.containsMouse ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                    Rectangle { anchors.centerIn: parent; width: sm.pressed ? 26 : 32; height: width; radius: v.video && sm.containsMouse ? 9 : 16; color: v.video ? "#ff453a" : v.hue; Behavior on radius { NumberAnimation { duration: 200 * Load.k } } Behavior on width { NumberAnimation { duration: 140 } } Behavior on color { ColorAnimation { duration: 240 * Load.k } } }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: v.go(v.video ? "record" : "save") }
                }
                CapKey { big: true; cfg: v.cfg; label: "✕"; onClicked: v.cancelled() }
            }
        }
    }

    // ── спалах і політ знімка в кут ──
    Rectangle { id: flashBox; x: v.sel.x; y: v.sel.y; width: v.sel.width; height: v.sel.height; color: "#ffffff"; opacity: 0 }
    SequentialAnimation {
        id: flash
        property string act
        NumberAnimation { target: flashBox; property: "opacity"; to: 0.85; duration: 70 }
        ScriptAction { script: { ghost.from = v.sel; ghost.k = 0; ghost.visible = true; v.shown = false; fly.start() } }
        NumberAnimation { target: flashBox; property: "opacity"; to: 0; duration: 200 }
    }
    signal landed()
    ClippingRectangle {
        id: ghost
        property rect from
        property real k: 0
        readonly property size end: v.cardSize(from.width, from.height)
        readonly property real z1: from.width > 0 ? width / from.width : 1
        visible: false; color: "#000000"; radius: 4 + 14 * k
        width: from.width + (end.width - from.width) * k; height: from.height + (end.height - from.height) * k
        x: from.x + (v.width - 24 - 8 - end.width - from.x) * k; y: from.y + (v.height - 24 - 60 - end.height - from.y) * k
        Image { cache: false; source: ghost.visible ? v.shot : ""; width: v.width * ghost.z1; height: v.height * ghost.z1; x: -ghost.from.x * ghost.z1; y: -ghost.from.y * ghost.z1 }
    }
    // така сама формула в картці результату, тому стику не видно
    function cardSize(w, h) { const k = Math.min(284 / Math.max(1, w), 190 / Math.max(1, h)); return Qt.size(284, Math.max(70, Math.min(190, h * 284 / Math.max(1, w)))) }
    SequentialAnimation {
        id: fly
        ParallelAnimation {
            NumberAnimation { target: ghost; property: "k"; from: 0; to: 1; duration: 520; easing.type: Easing.InOutCubic }
            SequentialAnimation { PauseAnimation { duration: 160 } NumberAnimation { target: plane; property: "opacity"; to: 0; duration: 240 } }
        }
        ScriptAction { script: v.landed() }
        PauseAnimation { duration: 160 }
        ScriptAction { script: ghost.visible = false }
    }
}
