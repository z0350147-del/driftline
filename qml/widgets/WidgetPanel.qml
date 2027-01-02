import QtQuick
import qs.qml.core

// бічна панель редактора: каталог із пошуком, а коли віджет вибрано, то всі його вигляди й розмір
Rectangle {
    id: p
    property var cfg
    property var s
    property var h
    property var board
    property bool lock: false
    property var d: null            // вибраний віджет
    property bool adding: false
    property bool tuning: false
    property bool on: false         // панель показано
    property string mode: "add"     // вміст міняється лише поки панель видно, тож не блимає під час закриття
    readonly property bool typing: find.activeFocus || words.activeFocus || code.activeFocus
    signal add(string type, string look)
    signal look(string look)
    signal pulled(var o, var at)    // at у координатах панелі
    signal dropped(bool done)
    signal copy()
    signal send()
    signal remove()
    signal back()                   // до каталогу
    signal closed()
    signal leave()                  // повернути клавіатуру редактору

    property bool picking: false    // вибирають фото для віджета
    readonly property bool photo: kind === "photo" || kind === "iosPhoto"
    readonly property string pic: photo ? (kept?.text ?? "").trim().replace(/^~(?=\/)/, Dirs.home) : ""
    onIdChanged: picking = false
    onOnChanged: if (!on) picking = false
    onModeChanged: picking = false

    property var kept: null
    onDChanged: { if (d) kept = d; settle() }
    onAddingChanged: settle()
    onTuningChanged: settle()
    function settle() { if (d && tuning) mode = "edit"; else if (adding) mode = "add" }
    readonly property string kind: kept?.type ?? ""
    readonly property string id: kept?.id ?? ""

    property real room              // скільки місця по висоті; з вибраним віджетом панель лише така, як треба
    height: picking ? Math.min(room, 720) : mode === "edit" ? Math.min(room, looks.y + looks.height + tune.height + 24) : room
    width: mode === "add" ? 544 : 372; radius: 30; color: "#000000"; border { width: 1; color: "#26ffffff" }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: p.leave(); onWheel: w => { if (!p.picking) (p.mode === "add" ? shelf : looks).go(-w.angleDelta.y * 1.4) } }

    // плитки по дві в ряд; широкі займають увесь ряд, інакше їх не розгледіти
    readonly property int rail: 156          // розділи ліворуч у каталозі
    readonly property real inner: 340
    function wide(o) { return o.w / o.h > (WidgetKit.ios(o.type) ? 2 : 2.6) }
    function pack(list) {
        const half = (inner - 10) / 2, out = []
        let y = 0, n = 0
        for (const o of list.filter(o => !wide(o))) { out.push({ o: o, x: n % 2 * (half + 10), y: y, w: half, h: 128 }); if (n++ % 2) y += 138 }
        if (n % 2) y += 138
        for (const o of list.filter(wide)) { const h = Math.max(92, Math.min(WidgetKit.ios(o.type) ? 190 : 128, (inner - 24) * o.h / o.w + 44)); out.push({ o: o, x: 0, y: y, w: inner, h: h }); y += h + 10 }
        return { list: out, h: y }
    }
    readonly property string paint: board.items.find(o => WidgetKit.ios(o.type) && o.paint)?.paint ?? "ios"
    function tiles(t) { return t.looks.map(l => ({ type: t.id, look: l[0], name: l[1], w: l[2], h: l[3], bare: l[0] === "wave" && t.id === "viz", paint: paint })) }

    component Roll: Flickable {
        id: r
        readonly property real most: Math.max(0, contentHeight - height)
        property real want: 0
        function go(step) { want = Math.max(0, Math.min(most, want + step)); roll.to = want; roll.restart() }
        function reset() { roll.stop(); want = 0; contentY = 0 }
        onMostChanged: if (want > most) go(0)
        NumberAnimation { id: roll; target: r; property: "contentY"; duration: 280; easing.type: Easing.OutCubic }
        interactive: false; clip: true; contentWidth: width
    }
    component Bar: Rectangle {
        property var view
        visible: view.visible && view.most > 1; x: p.width - 9; width: 4; radius: 2; color: "#4dffffff"
        height: Math.max(30, view.height * view.height / Math.max(1, view.contentHeight)); y: view.y + (view.height - height) * view.contentY / Math.max(1, view.most)
    }
    component Act: Rectangle {
        id: act
        property string icon
        property string label
        property bool danger: false
        signal clicked()
        height: 42; radius: 21; color: am.containsMouse ? danger ? "#d9485f" : "#3a3a3c" : "#1c1c1e"
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        scale: am.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
        Row { anchors.centerIn: parent; spacing: 9
            Icon { width: 17; height: 17; anchors.verticalCenter: parent.verticalCenter; name: act.icon; tint: "#ffffff" }
            Text { anchors.verticalCenter: parent.verticalCenter; text: act.label; color: "#ffffff"; font { pixelSize: 13; bold: true } } }
        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); act.clicked() } }
    }

    // ── каталог ──
    property int cat: -1
    property string query: ""
    onCatChanged: shelf.reset()
    onQueryChanged: shelf.reset()
    onLockChanged: shelf.reset()
    readonly property var plan: {
        const q = query.trim().toLowerCase(), out = []
        let y = 0
        for (const t of WidgetKit.types) {
            if (lock && WidgetKit.deskOnly.indexOf(t.id) >= 0 || !q && cat >= 0 && t.cat !== cat) continue
            const all = tiles(t), list = !q || (t.name + " " + WidgetKit.cats[t.cat]).toLowerCase().includes(q) ? all : all.filter(o => o.name.toLowerCase().includes(q))
            if (!list.length) continue
            const k = pack(list)
            out.push({ name: t.name, y: y, h: k.h + 34, list: k.list }); y += k.h + 48
        }
        return out
    }
    Item {
        anchors.fill: parent; visible: p.mode === "add"
        Text { x: 20; y: 16; text: L.t("Додати віджет"); color: "#ffffff"; font { pixelSize: 19; bold: true } }
        Text { x: 20; y: 41; text: L.t("Клацни або перетягни на екран"); color: "#99ffffff"; font.pixelSize: 12 }
        Rectangle {
            x: 16; y: 68; width: p.width - 32; height: 42; radius: 21; color: "#1c1c1e"; border { width: find.activeFocus ? 2 : 0; color: p.cfg.color1 }
            Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: "search"; tint: "#99ffffff" }
            TextInput {
                font.family: Theme.face
                KeySound {}
                id: find
                anchors { fill: parent; leftMargin: 42; rightMargin: 40 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; color: "#ffffff"; font.pixelSize: 14; maximumLength: 40; selectByMouse: true
                onTextEdited: p.query = text
                onAccepted: p.leave()
                Keys.onEscapePressed: { if (text) { text = ""; p.query = "" } else p.leave() }
                Text { visible: !find.text; anchors.verticalCenter: parent.verticalCenter; text: L.t("Знайти віджет"); color: "#80ffffff"; font.pixelSize: 14 }
            }
            Text { visible: find.text !== ""; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "✕"; color: "#99ffffff"; font.pixelSize: 13
                MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { find.text = ""; p.query = "" } } }
        }
        Column {
            x: 16; y: 124; width: p.rail; spacing: 4; opacity: p.query ? 0.4 : 1
            Repeater {
                model: [[-1, "apps"], [7, "phone"], [0, "timer"], [1, "note"], [2, "bolt"], [3, "cloud"], [4, "heart"], [5, "calc"], [6, "star"]]
                Rectangle {
                    id: c
                    required property var modelData
                    readonly property bool on: !p.query && p.cat === modelData[0]
                    width: p.rail; height: 42; radius: 21; color: on ? p.cfg.color1 : cm.containsMouse ? "#2c2c2e" : "transparent"; Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                    Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: c.modelData[1]; tint: c.on ? Theme.bg : "#ffffff" }
                    Text { x: 42; width: parent.width - 50; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: c.modelData[0] < 0 ? L.t("Усі") : WidgetKit.cats[c.modelData[0]]; color: c.on ? Theme.bg : "#ffffff"; font { pixelSize: 13; bold: true } }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); find.text = ""; p.query = ""; p.cat = c.modelData[0] } }
                }
            }
        }
        Roll {
            id: shelf
            x: 16 + p.rail + 16; y: 124; width: p.inner; height: p.height - y - 14
            contentHeight: p.plan.length ? p.plan[p.plan.length - 1].y + p.plan[p.plan.length - 1].h : 0
            Repeater {
                model: p.plan
                Item {
                    id: g
                    required property var modelData
                    y: modelData.y; width: p.inner; height: modelData.h
                    // малюємо лише те, що видно: віджетів понад сотню
                    readonly property bool near: y < shelf.contentY + shelf.height + 260 && y + height > shelf.contentY - 260
                    Text { x: 4; y: 2; text: g.modelData.name; color: "#99ffffff"; font { pixelSize: 13; bold: true } }
                    Loader {
                        y: 28; active: g.near && p.on && p.mode === "add"
                        sourceComponent: Item { Repeater { model: g.modelData.list
                            LookTile {
                                required property var modelData
                                x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
                                cfg: p.cfg; s: p.s; h: p.h; o: modelData.o; live: p.on; grab: true
                                count: p.board.items.filter(i => i.type === o.type && i.look === o.look).length
                                onPicked: p.add(o.type, o.look)
                                onPulled: at => p.pulled(o, mapToItem(p, at.x, at.y))
                                onDropped: done => p.dropped(done)
                            } } }
                    }
                }
            }
        }
        Bar { view: shelf }
        Text { visible: !p.plan.length; x: shelf.x; y: 300; width: shelf.width; horizontalAlignment: Text.AlignHCenter; text: L.t("Нічого не знайдено"); color: "#99ffffff"; font.pixelSize: 14 }
    }

    // ── вибраний віджет ──
    Item {
        anchors.fill: parent; visible: p.mode === "edit" && p.kept !== null && !p.picking
        EditKnob { x: 14; y: 14; cfg: p.cfg; icon: "back"; onClicked: p.back() }
        Text { x: 62; y: 14; width: p.width - 124; text: WidgetKit.type(p.kind)?.name ?? ""; color: "#ffffff"; elide: Text.ElideRight; font { pixelSize: 17; bold: true } }
        Text { x: 62; y: 35; text: L.t("Обери вигляд"); color: "#99ffffff"; font.pixelSize: 12 }
        Roll {
            id: looks
            readonly property var plan: p.kind ? p.pack(p.tiles(WidgetKit.type(p.kind))) : { list: [], h: 0 }
            onPlanChanged: reset()
            x: 16; y: 66; width: p.inner; height: Math.min(contentHeight, p.room - y - tune.height - 24); contentHeight: plan.h
            Repeater {
                model: p.on && p.mode === "edit" ? looks.plan.list : []
                LookTile {
                    required property var modelData
                    x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
                    cfg: p.cfg; s: p.s; h: p.h; live: p.on; sel: p.kept?.look === modelData.o.look
                    o: p.kept?.text ? Object.assign({ text: p.kept.text }, modelData.o) : modelData.o
                    onPicked: p.look(modelData.o.look)
                }
            }
        }
        Bar { view: looks }
        Column {
            id: tune
            x: 16; y: looks.y + looks.height + 8; width: p.inner; spacing: 8
            Rectangle {
                visible: WidgetKit.words[p.kind] !== undefined; width: parent.width; height: 42; radius: 21; color: "#1c1c1e"; border { width: words.activeFocus ? 2 : 0; color: p.cfg.color1 }
                TextInput {
                    font.family: Theme.face
                    KeySound {}
                    id: words
                    anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                    verticalAlignment: TextInput.AlignVCenter; clip: true; color: "#ffffff"; font.pixelSize: 14; maximumLength: 200; selectByMouse: true
                    property string who: ""
                    readonly property string next: p.id
                    onNextChanged: { save(); who = next; text = p.kept?.text ?? "" }
                    onTextEdited: later.restart()
                    onAccepted: { save(); p.leave() }
                    Keys.onEscapePressed: { save(); p.leave() }
                    function save() { if (!later.running) return; later.stop(); if (p.board.find(who)) p.board.patch(who, { text: text }) }
                    Timer { id: later; interval: 500; onTriggered: if (p.board.find(words.who)) p.board.patch(words.who, { text: words.text }) }
                    Text { visible: !words.text; anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight; text: WidgetKit.words[p.kind] ?? ""; color: "#80ffffff"; font.pixelSize: 14 }
                }
            }
            Row { visible: p.photo; spacing: 8
                Act { width: p.pic ? (p.inner - 8) / 2 : p.inner; icon: "image"; label: p.pic ? L.t("Інше фото") : L.t("Вибрати фото"); onClicked: p.picking = true }
                Act { visible: p.pic !== ""; width: (p.inner - 8) / 2; icon: "spark"; label: L.t("Зі шпалер"); onClicked: p.board.patch(p.id, { text: "" }) } }
            // скрипт «Консолі»: зберігається лише кнопкою, щоб недописана команда не виконалась під час набору
            Column {
                visible: p.kind === "console"; width: parent.width; spacing: 8
                Flow {
                    width: parent.width; spacing: 6
                    Repeater {
                        model: WidgetKit.scripts
                        EditKnob { required property var modelData; cfg: p.cfg; label: modelData[0]; on: code.text === modelData[1]; onClicked: code.text = modelData[1] }
                    }
                }
                Rectangle {
                    width: parent.width; height: Math.max(96, Math.min(180, p.room - 620)); radius: 18; color: "#1c1c1e"; border { width: code.activeFocus ? 2 : 0; color: p.cfg.color1 }
                    Flickable {
                        id: paper
                        anchors.fill: parent; anchors.margins: 12; clip: true; contentWidth: width; contentHeight: code.height; boundsBehavior: Flickable.StopAtBounds
                        TextEdit {
                            id: code
                            width: paper.width; height: Math.max(implicitHeight, paper.height)
                            color: "#ffffff"; wrapMode: TextEdit.WrapAnywhere; textFormat: TextEdit.PlainText; selectByMouse: true; font { family: "monospace"; pixelSize: 12 }
                            function source() { return p.kept?.type === "console" ? p.kept.text || WidgetKit.scripts[0][1] : "" }
                            readonly property string saved: source()
                            readonly property bool fresh: text !== saved
                            readonly property string who: p.id
                            property string shown: ""
                            // source(), а не saved: під час зміни віджета прив'язка може ще не оновитись
                            function load() { if (who !== shown || !activeFocus) { shown = who; text = source() } }
                            onWhoChanged: load()
                            onSavedChanged: load()
                            function store() {
                                if (!p.board.find(shown)) return
                                if (fresh) p.board.patch(shown, { text: text.slice(0, 4000) })
                                else Consoles.run(saved, p.kept?.every ?? 30)
                            }
                            onCursorRectangleChanged: {
                                const r = cursorRectangle
                                if (r.y < paper.contentY) paper.contentY = r.y
                                else if (r.y + r.height > paper.contentY + paper.height) paper.contentY = r.y + r.height - paper.height
                            }
                            Keys.onPressed: e => {
                                if (e.key === Qt.Key_Escape) p.leave()
                                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && e.modifiers & Qt.ControlModifier) store()
                                else return
                                e.accepted = true
                            }
                        }
                    }
                }
                Row {
                    spacing: 6
                    Text { width: 84; height: 36; leftPadding: 6; verticalAlignment: Text.AlignVCenter; text: L.t("Оновлювати"); color: "#99ffffff"; elide: Text.ElideRight; font.pixelSize: 12 }
                    Repeater {
                        model: [[5, L.t("5 с")], [30, L.t("30 с")], [60, L.t("1 хв")], [300, L.t("5 хв")]]
                        EditKnob { required property var modelData; cfg: p.cfg; label: modelData[1]; on: (p.kept?.every ?? 30) === modelData[0]; onClicked: p.board.patch(p.id, { every: modelData[0] }) }
                    }
                }
                Act { width: parent.width; icon: code.fresh ? "play" : "restart"; label: code.fresh ? L.t("Зберегти й запустити") : L.t("Запустити ще раз"); onClicked: code.store() }
            }
            Rectangle {
                width: parent.width; height: 48; radius: 24; color: "#1c1c1e"
                Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: L.t("Розмір"); color: "#ffffff"; font.pixelSize: 13 }
                Rectangle { x: 96; anchors.verticalCenter: parent.verticalCenter; width: 176; height: 8; radius: 4; color: "#3a3a3c" }
                Slide { x: 96; anchors.verticalCenter: parent.verticalCenter; width: 176; cfg: p.cfg; value: ((p.kept?.k ?? 1) - 0.5) / 2; onMoved: v => p.board.resize(p.id, 0.5 + v * 2) }
                Text { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: Math.round((p.kept?.k ?? 1) * 100) + "%"; color: "#ffffff"; font { pixelSize: 13; bold: true } }
            }
            Rectangle {
                id: plate
                readonly property bool yes: p.kept?.bare !== true
                visible: p.kind !== "shape" && p.kind !== "board" && !WidgetKit.ios(p.kind) && !(p.kind === "player" && p.kept?.look === "block")
                width: parent.width; height: 48; radius: 24; color: pm.containsMouse ? "#2c2c2e" : "#1c1c1e"
                Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: L.t("Картка під віджетом"); color: "#ffffff"; font.pixelSize: 13 }
                Rectangle { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; width: 46; height: 28; radius: 14; color: plate.yes ? p.cfg.color1 : "#48484a"; Behavior on color { ColorAnimation { duration: 200 * Load.k } }
                    Rectangle { y: 4; x: plate.yes ? 22 : 4; width: 20; height: 20; radius: 10; color: plate.yes ? Theme.bg : "#ffffff"; Behavior on x { NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } } } }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.board.patch(p.id, { bare: plate.yes }) } }
            }
            // колір один на всі віджети iOS, щоб не сперечались між собою
            Column {
                visible: WidgetKit.ios(p.kind); width: parent.width; spacing: 6
                Text { x: 4; text: L.t("Колір усіх віджетів iOS"); color: "#99ffffff"; font.pixelSize: 12 }
                Row { spacing: 6
                    Repeater { model: [["ios", L.t("Як в iOS")], ["theme", L.t("Під тему")], ["glass", L.t("Прозорі")]]
                        EditKnob { required property var modelData; cfg: p.cfg; label: modelData[1]; on: (p.kept?.paint ?? "ios") === modelData[0]; onClicked: p.board.commit(p.board.items.map(o => WidgetKit.ios(o.type) ? Object.assign({}, o, { paint: modelData[0] }) : o)) } } }
            }
            Act { visible: WidgetKit.deskOnly.indexOf(p.kind) < 0; width: parent.width; icon: p.lock ? "desk" : "lock"; label: p.lock ? L.t("Додати й на робочий стіл") : L.t("Додати й на екран блокування"); onClicked: p.send() }
            Row { spacing: 8
                Act { width: (p.inner - 8) / 2; icon: "copy"; label: L.t("Копія"); onClicked: p.copy() }
                Act { width: (p.inner - 8) / 2; icon: "trash"; label: L.t("Прибрати"); danger: true; onClicked: p.remove() } }
        }
    }
    // ── фото з теки ──
    Item {
        anchors.fill: parent; visible: p.picking
        EditKnob { x: 14; y: 14; cfg: p.cfg; icon: "back"; onClicked: p.picking = false }
        Text { x: 62; y: 14; text: L.t("Вибрати фото"); color: "#ffffff"; font { pixelSize: 17; bold: true } }
        Text { x: 62; y: 35; text: L.t("Клацни фото, і воно стане у віджет"); color: "#99ffffff"; font.pixelSize: 12 }
        PhotoPick { x: 16; y: 66; width: p.inner; height: p.height - y - 14; cfg: p.cfg; open: p.picking; now: p.pic; onPicked: f => { p.board.patch(p.id, { text: f }); p.picking = false } }
    }
    EditKnob { x: p.width - 50; y: 14; cfg: p.cfg; label: "✕"; width: 36; onClicked: p.closed() }
}
