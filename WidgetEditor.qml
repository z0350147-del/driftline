import QtQuick
import Quickshell

// керування розкладкою: галерея знизу і панель над вибраним віджетом
Item {
    id: e
    property var cfg
    property var s
    property var h
    property var board
    property bool open: false
    property bool lock: false
    property int cat: 0
    property bool canUndo: false
    property bool folded: false     // лишається тільки верхній рядок галереї
    onOpenChanged: folded = false
    property bool calm: false       // тягнуть частину замка: галерея відступає
    readonly property bool sets: cat < 0      // відкрито готові набори
    signal setPicked(var set)
    signal browse()                 // відкрили розділ галереї
    property var ghost: null        // віджет, який тягнуть із галереї
    signal undo()
    signal send(var widget)         // скопіювати на інше поле
    signal closed()
    signal place(bool lock)
    readonly property var d: board.sel ? board.find(board.sel) ?? null : null
    readonly property var box: d ? board.boxOf(d.id) : null
    property int sub: 0
    onCatChanged: sub = 0
    onLockChanged: sub = 0
    readonly property var groups: WidgetKit.groups(cat, lock)
    readonly property var tiles: groups[Math.min(sub, groups.length - 1)]?.list ?? []
    readonly property bool typing: noteInput.activeFocus
    readonly property bool wordy: !!d && WidgetKit.words[d.type] !== undefined

    function add(type, look, x, y) {
        const o = { id: type + "-" + Date.now().toString(36), type: type, look: look, k: 1 }
        const at = x === undefined ? WidgetKit.spot(o, board.items, width, height) : { x: x, y: y }
        board.commit(board.items.concat(Object.assign(o, at))); board.sel = o.id
    }
    property int way: 1             // куди гортаємо вигляд
    function turn(step) {
        const l = WidgetKit.type(d.type).looks, i = l.findIndex(x => x[0] === d.look)
        const next = Object.assign({}, d, { look: l[(i + step + l.length) % l.length][0] }), z = WidgetKit.size(next)
        way = step; if (box) box.dir = step
        board.patch(d.id, { look: next.look, x: Math.max(0, Math.min(d.x, width - z[0])), y: Math.max(0, Math.min(d.y, height - z[1])) })
    }
    function copy() { const z = WidgetKit.size(d); const o = Object.assign({}, d, { id: d.type + "-" + Date.now().toString(36) }); Object.assign(o, WidgetKit.spot(o, board.items, width, height)); board.commit(board.items.concat(o)); board.sel = o.id }
    function nudge(dx, dy) { if (!d) return; const z = WidgetKit.size(d); board.patch(d.id, { x: Math.max(0, Math.min(width - z[0], d.x + dx)), y: Math.max(0, Math.min(height - z[1], d.y + dy)) }) }

    component Knob: Rectangle {
        id: kn
        property string icon
        property string label
        property string tip
        property bool on: false
        property bool danger: false
        property int push: 0        // стрілки штовхаються у свій бік
        signal clicked()
        width: label ? kl.implicitWidth + 24 : 36; height: 36; radius: 18
        color: on ? e.cfg.color1 : km.containsMouse ? danger ? "#d9485f" : "#3a3a3c" : "#1c1c1e"
        Behavior on color { ColorAnimation { duration: 160 } }
        transform: Translate { x: km.pressed ? kn.push * 5 : 0; Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 4 } } }
        scale: km.pressed ? 0.88 : 1
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 3 } }
        Text { id: kl; anchors.centerIn: parent; text: kn.label; color: kn.on ? Theme.bg : "#ffffff"; font { pixelSize: 13; bold: true } }
        Icon { anchors.centerIn: parent; width: 18; height: 18; visible: !kn.label; name: kn.icon; tint: kn.on ? Theme.bg : "#ffffff" }
        MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); kn.clicked() } }
        Rectangle {
            visible: km.containsMouse && kn.tip !== ""; z: 9; anchors.horizontalCenter: parent.horizontalCenter; y: -32; width: kt.implicitWidth + 18; height: 26; radius: 13; color: "#000000"; border { width: 1; color: "#33ffffff" }
            Text { id: kt; anchors.centerIn: parent; text: kn.tip; color: "#ffffff"; font.pixelSize: 11 }
        }
    }

    // ── панель вибраного віджета ──
    Rectangle {
        id: bar
        visible: e.open && !!e.box && !e.board.moving
        readonly property real bx: e.box ? e.box.x + e.box.width / 2 : 0
        readonly property bool above: e.box ? e.box.y > height + 60 : true
        width: tools.width + 16; height: (e.wordy ? 96 : 52); radius: 26; color: "#000000"; border { width: 1; color: "#26ffffff" }
        x: Math.max(10, Math.min(e.width - width - 10, bx - width / 2))
        y: e.box ? above ? e.box.y - height - 18 : e.box.y + e.box.height + 20 : 0
        // панель пливе за віджетом, а не стрибає
        property bool glide: false
        Behavior on x { enabled: bar.glide; SmoothedAnimation { velocity: -1; duration: 260 } }
        Behavior on y { enabled: bar.glide; SmoothedAnimation { velocity: -1; duration: 260 } }
        Timer { interval: 80; running: bar.visible; onTriggered: bar.glide = true }
        onVisibleChanged: if (visible) hop.restart(); else glide = false
        NumberAnimation { id: hop; target: bar; property: "scale"; from: 0.8; to: 1; duration: 320; easing.type: Easing.OutBack }
        MouseArea { anchors.fill: parent }
        Row {
            id: tools
            x: 8; y: 8; spacing: 6
            Knob { label: "‹"; push: -1; tip: L.t("Інший вигляд"); onClicked: e.turn(-1) }
            Item { width: 128; height: 36
                Swap { width: parent.width; y: 1; dir: e.way; value: e.d ? WidgetKit.look(e.d.type, e.d.look)[1] : ""; bold: true }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 19; text: e.d ? WidgetKit.type(e.d.type).name : ""; color: "#99ffffff"; font.pixelSize: 11 }
            }
            Knob { label: "›"; push: 1; tip: L.t("Інший вигляд"); onClicked: e.turn(1) }
            Knob { label: "−"; tip: L.t("Менше"); onClicked: e.board.resize(e.d.id, e.d.k - 0.1) }
            Text { width: 44; height: 36; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: Math.round((e.box?.k ?? 1) * 100) + "%"; color: "#ffffff"; font.pixelSize: 13 }
            Knob { label: "+"; tip: L.t("Більше"); onClicked: e.board.resize(e.d.id, e.d.k + 0.1) }
            Knob { icon: "fill"; tip: L.t("Фон"); on: !!e.d && !e.d.bare; onClicked: e.board.patch(e.d.id, { bare: !e.d.bare }) }
            Knob { icon: "copy"; tip: L.t("Копія"); onClicked: e.copy() }
            Knob { visible: !!e.d && WidgetKit.deskOnly.indexOf(e.d.type) < 0; icon: e.lock ? "desk" : "lock"; tip: e.lock ? L.t("Додати й на стіл") : L.t("Додати й на замок"); onClicked: e.send(e.d) }
            Knob { icon: "trash"; tip: L.t("Прибрати"); danger: true; onClicked: { const id = e.d.id; e.board.sel = ""; e.board.remove(id) } }
        }
        Rectangle {
            visible: e.wordy; x: 8; y: 50; width: parent.width - 16; height: 38; radius: 19; color: "#1c1c1e"
            TextInput {
                KeySound {}
                id: noteInput
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; color: "#ffffff"; font.pixelSize: 14; maximumLength: 200; selectByMouse: true
                readonly property string who: e.wordy ? e.d.id : ""
                onWhoChanged: text = e.d?.text ?? ""
                onTextEdited: later.restart()
                onAccepted: { save(); e.forceActiveFocus() }
                Keys.onEscapePressed: { save(); e.forceActiveFocus() }
                function save() { later.stop(); if (who && text !== (e.d.text ?? "")) e.board.patch(who, { text: text }) }
                Timer { id: later; interval: 500; onTriggered: noteInput.save() }
                Text { visible: !noteInput.text; anchors.verticalCenter: parent.verticalCenter; text: e.wordy ? WidgetKit.words[e.d.type] : ""; color: "#80ffffff"; font.pixelSize: 14 }
            }
        }
    }

    // ── галерея ──
    Rectangle {
        id: dock
        property real k: e.open ? e.board.moving || e.calm || e.ghost ? 0.12 : 1 : 0
        Behavior on k { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
        visible: k > 0.01; opacity: Math.min(1, k * 2)
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(1180, parent.width - 60); height: 304; radius: 34; color: "#000000"; border { width: 1; color: "#26ffffff" }
        property real shown: e.folded ? 66 : height + 24
        Behavior on shown { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
        y: parent.height - shown * k
        MouseArea { anchors.fill: parent; onWheel: w => shelf.go(-(w.angleDelta.y || w.angleDelta.x) * 1.5) }
        Row {
            x: 16; y: 14; spacing: 6
            Knob { label: L.t("Стіл"); on: !e.lock; onClicked: e.place(false) }
            Knob { label: L.t("Замок"); on: e.lock; onClicked: e.place(true) }
            Item { width: 14; height: 1 }
            Knob { label: L.t("Набори"); on: e.sets; onClicked: { e.cat = -1; e.folded = false; e.browse() } }
            Repeater { model: WidgetKit.cats; Knob { required property string modelData; required property int index; label: modelData; on: e.cat === index; onClicked: { e.cat = index; e.folded = false; e.browse() } } }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 16; y: 14; spacing: 6
            Knob { icon: "back"; tip: L.t("Скасувати, Ctrl+Z"); opacity: e.canUndo ? 1 : 0.4; onClicked: e.undo() }
            Knob { icon: "grid"; tip: L.t("Розкласти рівно"); onClicked: e.board.commit(WidgetKit.tidy(e.board.items, e.width, e.height)) }
            Knob { icon: "trash"; tip: L.t("Прибрати всі"); danger: true; onClicked: { e.board.sel = ""; e.board.commit([]) } }
            Knob { label: e.folded ? "▴" : "▾"; tip: e.folded ? L.t("Показати галерею, Tab") : L.t("Сховати галерею, Tab"); onClicked: e.folded = !e.folded }
            Knob { label: L.t("Готово"); on: true; onClicked: e.closed() }
        }
        // що саме: кільце, вода, графік…
        Row {
            id: kinds
            x: 16; y: 62; spacing: 6
            Repeater {
                model: e.groups.map(g => g.name)
                Rectangle {
                    id: kd
                    required property string modelData
                    required property int index
                    readonly property bool sel: e.sub === index
                    width: kt2.implicitWidth + 26; height: 32; radius: 16; color: km2.containsMouse && !sel ? "#2c2c2e" : "transparent"
                    border { width: sel ? 2 : 1; color: sel ? e.cfg.color1 : "#33ffffff" }
                    Behavior on color { ColorAnimation { duration: 160 } }
                    transform: Appear { delay: kd.index * 35; from: 14; key: e.cat }
                    scale: km2.pressed ? 0.92 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Text { id: kt2; anchors.centerIn: parent; text: kd.modelData; color: kd.sel ? e.cfg.color1 : "#ccffffff"; font { pixelSize: 13; bold: kd.sel } }
                    MouseArea { id: km2; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); e.sub = kd.index } }
                }
            }
        }
        Text { visible: e.sets; x: 22; y: 68; text: e.lock ? L.t("Набір замінить віджети й частини замка. Скасувати: Ctrl+Z") : L.t("Набір замінить віджети на столі. Скасувати: Ctrl+Z"); color: "#99ffffff"; font.pixelSize: 13 }
        Loader {
            anchors.horizontalCenter: parent.horizontalCenter; y: 100; active: e.open && e.sets
            sourceComponent: Row { spacing: 10; Repeater { model: WidgetSets.all; SetTile { required property var modelData; cfg: e.cfg; s: e.s; h: e.h; set: modelData; lock: e.lock; onPicked: e.setPicked(set) } } }
        }
        // гортання: коліщатко, потягнути вбік або стрілки з країв
        Repeater {
            model: [-1, 1]
            Rectangle {
                required property int modelData
                z: 3; x: modelData < 0 ? 22 : dock.width - 62; y: 154; width: 40; height: 40; radius: 20
                color: am.containsMouse ? e.cfg.color1 : "#e63a3a3c"; border { width: 1; color: "#33ffffff" }
                readonly property bool can: shelf.most > 1 && (modelData < 0 ? shelf.want > 1 : shelf.want < shelf.most - 1)
                opacity: can ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 180 } }
                scale: am.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Text { anchors.centerIn: parent; text: parent.modelData < 0 ? "‹" : "›"; color: am.containsMouse ? Theme.bg : "#ffffff"; font { pixelSize: 20; bold: true } }
                MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); shelf.go(parent.modelData * 546) } }
            }
        }
        ListView {
            id: shelf
            readonly property real most: Math.max(0, contentWidth - width)
            property real want: 0
            function put(x) { roll.stop(); want = Math.max(0, Math.min(most, x)); contentX = want }
            function go(step) { want = Math.max(0, Math.min(most, want + step)); roll.to = want; roll.restart() }
            onModelChanged: { roll.stop(); want = 0; contentX = 0 }
            NumberAnimation { id: roll; target: shelf; property: "contentX"; duration: 300; easing.type: Easing.OutCubic }
            interactive: false
            x: most > 0 ? 16 : (dock.width - contentWidth) / 2; y: 110; width: dock.width - 32; height: 158; orientation: ListView.Horizontal; spacing: 10; clip: true
            model: e.tiles
            delegate: Rectangle {
                id: tile
                required property var modelData
                required property int index
                readonly property int count: e.board.items.filter(o => o.type === modelData.type && o.look === modelData.look).length
                width: 172; height: 156; radius: 22; color: tm.containsMouse ? "#2c2c2e" : "#1c1c1e"
                Behavior on color { ColorAnimation { duration: 160 } }
                transform: Appear { delay: Math.min(tile.index, 7) * 40; from: 30; key: e.open ? e.cat * 10 + e.sub + 1 : false }
                Item { width: 172; height: 108
                    WidgetFace { anchors.centerIn: parent; cfg: e.cfg; s: e.s; h: e.h; d: tile.modelData; k: Math.min(148 / tile.modelData.w, 92 / tile.modelData.h); live: e.open; enabled: false
                        scale: tm.containsMouse ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } } }
                Text { width: 172; y: 112; horizontalAlignment: Text.AlignHCenter; text: tile.modelData.name; color: "#ffffff"; font { pixelSize: 13; bold: true } }
                Text { width: 172; y: 130; horizontalAlignment: Text.AlignHCenter; text: tile.modelData.sub; color: "#99ffffff"; font.pixelSize: 11 }
                Rectangle { visible: tile.count > 0; x: 142; y: 8; width: 22; height: 22; radius: 11; color: e.cfg.color1; Text { anchors.centerIn: parent; text: tile.count; color: Theme.bg; font { pixelSize: 11; bold: true } } }
                MouseArea {
                    id: tm
                    anchors.fill: parent; hoverEnabled: true; preventStealing: true
                    property point from
                    property real grabX: 0      // де був палець на полиці
                    property real start: 0
                    property bool swipe: false
                    onWheel: w => shelf.go(-(w.angleDelta.y || w.angleDelta.x) * 1.5)
                    onPressed: ev => { from = Qt.point(ev.x, ev.y); swipe = false; start = shelf.contentX; grabX = mapToItem(dock, ev.x, ev.y).x }
                    onPositionChanged: ev => {
                        if (!pressed) return
                        const p = mapToItem(e, ev.x, ev.y)
                        // угору: тягнемо віджет, вбік: гортаємо полицю
                        const side = mapToItem(dock, ev.x, ev.y).x - grabX
                        if (!e.ghost && !swipe && Math.abs(side) > 12 && Math.abs(side) > Math.abs(from.y - ev.y)) swipe = true
                        if (swipe) { shelf.put(start - side); return }
                        if (!e.ghost && from.y - ev.y > 14) e.ghost = { type: tile.modelData.type, look: tile.modelData.look, w: tile.modelData.w, h: tile.modelData.h }
                        if (e.ghost) { shade.x = p.x - e.ghost.w / 2; shade.y = p.y - e.ghost.h / 2 }
                    }
                    onReleased: {
                        const g = e.ghost; e.ghost = null
                        if (g) e.add(g.type, g.look, Math.round(Math.max(0, Math.min(e.width - g.w, shade.x))), Math.round(Math.max(0, Math.min(e.height - g.h, shade.y))))
                    }
                    onCanceled: e.ghost = null
                    onClicked: ev => { if (!swipe && Math.abs(from.y - ev.y) < 14) { Sfx.pick(); e.add(tile.modelData.type, tile.modelData.look) } }
                }
            }
        }
        Text { visible: !e.sets; anchors.horizontalCenter: parent.horizontalCenter; y: 278; color: "#80ffffff"; font.pixelSize: 11; text: L.t("Клік додає, або витягни віджет угору   ·   коліщатко над віджетом міняє розмір   ·   стрілки рухають   ·   Del прибирає   ·   Tab ховає галерею   ·   Esc виходить") }
    }
    WidgetFace { id: shade; visible: !!e.ghost; cfg: e.cfg; s: e.s; h: e.h; d: e.ghost ?? ({ type: "logo", look: "mark" }); k: 1; opacity: 0.8; live: false }
}
