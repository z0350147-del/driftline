import Quickshell
import QtQuick
import qs.qml.core
import qs.qml.dock
import qs.qml.wall

// вікно налаштувань. Пункти й сторінки описані в SettingsKit
Rectangle {
    id: view
    property var cfg
    property size desk
    property var themes: []
    property int page: 0
    property int was: 0
    signal picked(var theme)
    signal changed(string key, var value)
    signal closeRequested()
    signal moved(real dx, real dy)
    readonly property bool held: grip.pressed
    Binding { target: SettingsKit; property: "hud"; value: view.visible && view.page === 24 && view.query === "" && SettingsKit.opened["24/gameStats"] === true }
    width: 1076; height: 760; radius: 30
    color: Theme.bg
    border { width: 1; color: Theme.fade(0.14) }

    readonly property string query: side.text.trim().toLowerCase()
    readonly property var options: SettingsKit.options
    readonly property var found: !query ? [] : options.filter(o => o.type !== "head" && [o.title, o.sub ?? "", SettingsKit.pages[o.p][1]].concat((o.choices ?? []).map(c => c[0])).some(t => String(t).toLowerCase().includes(query)))
    readonly property var counts: found.reduce((m, o) => { m[o.p] = (m[o.p] ?? 0) + 1; return m }, {})
    readonly property var presets: page === 12 && looksTab === 2 ? (cfg.presets ?? []).map((p, i) => ({ type: "saved", title: p.name, sub: p.data.matugen ? L.t("Кольори зі шпалери") : L.t("Свої кольори"), index: i, look: [p.data.wallpaper, p.data.background, p.data.color1, p.data.textColor] })) : []
    readonly property var rows: found.length ? found : query || page === 0 || page === 16 || page === 17 || page === 22 || (page === 1 && wallTab === 0) || (page === 15 && dockTab === 1) || showLooks || showShared ? [] : SettingsKit.page(page, cfg).concat(presets.length ? [{ type: "head", title: L.t("Збережені") }] : [], presets)
    readonly property bool showThemes: rows.length === 0 && (query !== "" || page === 0)
    readonly property bool showAddons: query === "" && page === 22
    readonly property bool showWalls: query === "" && page === 1 && wallTab === 0
    readonly property bool showLooks: query === "" && page === 12 && looksTab < 2
    readonly property bool showShared: query === "" && page === 12 && looksTab === 3
    property int looksTab: 0
    readonly property bool showPicker: query === "" && page === 15 && dockTab === 1
    readonly property bool showProfile: query === "" && page === 14
    property int wallTab: 0
    property int dockTab: 0
    property int filter: 0
    function light(t) { return parseInt(t[1].slice(0, 2), 16) > 128 }
    readonly property var shownThemes: themes.filter(t => (filter === 0 || (filter === 2) === light(t)) && t[0].toLowerCase().includes(query))
    readonly property bool showPreview: query === "" && [2, 3, 4, 7, 10, 15].indexOf(page) >= 0
    readonly property int previewTall: page === 4 ? 254 : page === 10 ? 230 : 160      // меню й замок вищі за острів
    readonly property int bodyY: showPreview ? 70 + previewTall : page === 20 && query === "" ? 64 + cursors.tall : 56
    function reset() { side.text = "" }
    property int aim: -1            // куди йдемо, поки стара сторінка гасне
    function go(p) {
        reset(); forceActiveFocus()
        if (p !== page) { aim = p; leave.dir = SettingsKit.order.indexOf(p) >= SettingsKit.order.indexOf(page) ? 1 : -1; leave.restart() }
        else if (aim >= 0) { aim = -1; leave.stop(); enter.restart() }
    }
    function step(n) { const o = SettingsKit.order; go(o[(o.indexOf(aim >= 0 ? aim : page) + n + o.length) % o.length]) }

    // почав друкувати: пішов пошук. Стрілки вгору й униз гортають сторінки
    Keys.onPressed: e => {
        const plain = e.text.length === 1 && e.text >= " " && !(e.modifiers & (Qt.ControlModifier | Qt.MetaModifier))
        e.accepted = true
        if (e.key === Qt.Key_Down) step(1)
        else if (e.key === Qt.Key_Up) step(-1)
        else if (plain && showPicker) picker.type(e.text)
        else if (plain) side.type(e.text)
        else e.accepted = false
    }
    MouseArea { anchors.fill: parent; onClicked: view.forceActiveFocus() }

    SettingsSide {
        id: side
        height: parent.height; topLeftRadius: view.radius; bottomLeftRadius: view.radius; z: 1
        cfg: view.cfg; page: view.aim >= 0 ? view.aim : view.page; counts: view.counts
        onGo: p => view.go(p)
        onClosed: view.closeRequested()
    }

    Item {
        id: main
        x: 244; y: 20; width: 808; height: view.height - 36
        transform: Translate { id: slideIn }
        // стара сторінка відпливає, нова приїжджає з того боку, куди рухаєшся меню
        SequentialAnimation {
            id: leave
            property int dir: 1
            ParallelAnimation {
                NumberAnimation { target: main; property: "opacity"; to: 0; duration: 150 }
                NumberAnimation { target: slideIn; property: "y"; to: -18 * leave.dir; duration: 150; easing.type: Easing.InCubic }
            }
            ScriptAction { script: { // спершу сторінка, потім aim: інакше плашка в меню на мить вертається назад
                if (view.aim >= 0) view.page = view.aim; view.aim = -1 } }
        }
        ParallelAnimation {
            id: enter
            property int dir: 1
            NumberAnimation { target: main; property: "opacity"; from: 0; to: 1; duration: 260 }
            NumberAnimation { target: slideIn; property: "y"; from: 34 * enter.dir; to: 0; duration: Math.max(260, view.cfg.animationMs) * Load.k; easing.type: Easing.OutCubic }
            NumberAnimation { target: plate; property: "scale"; from: 0.5; to: 1; duration: 420; easing.type: Load.back; easing.overshoot: 2 }
            NumberAnimation { target: plate; property: "rotation"; from: -35 * enter.dir; to: 0; duration: 420; easing.type: Load.back }
            NumberAnimation { target: sample; property: "scale"; from: 0.95; to: 1; duration: 420; easing.type: Easing.OutCubic }
        }
        Connections { target: view; function onPageChanged() { if (view.aim >= 0 && view.aim !== view.page) { view.aim = -1; leave.stop() } const o = SettingsKit.order; enter.dir = o.indexOf(view.page) >= o.indexOf(view.was) ? 1 : -1; view.was = view.page; enter.restart() } }

        // ── заголовок ──
        MouseArea {
            id: grip
            property point at
            y: -20; width: parent.width; height: 68; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.ArrowCursor
            onPressed: e => { at = Qt.point(e.x, e.y); view.forceActiveFocus() }
            onPositionChanged: e => view.moved(e.x - at.x, e.y - at.y)
        }
        Rectangle {
            id: plate; width: 42; height: 42; radius: 14; color: view.cfg.color1
            Icon { id: badge; anchors.centerIn: parent; width: 24; height: 24; name: view.query ? "search" : SettingsKit.pages[view.page][0]; tint: Theme.bg; onNameChanged: nod.restart() }
            SequentialAnimation { id: nod
                NumberAnimation { target: badge; property: "rotation"; from: -28; to: 0; duration: 620; easing.type: Easing.OutElastic } }
        }
        T { x: 56; y: -1; text: view.query ? L.t("Пошук") : SettingsKit.pages[view.page][1]; font { pixelSize: 21; bold: true } }
        T { x: 56; y: 26; width: corner.x - x - 12; elide: Text.ElideRight; font.pixelSize: 12; text: view.query ? (view.found.length ? L.t("Знайдено: ") + view.found.length : view.shownThemes.length ? L.t("Знайдено тем: ") + view.shownThemes.length : L.t("Спробуй інше слово")) : SettingsKit.pages[view.page][2]; opacity: 0.55 }
        Row {
            id: corner
            anchors.right: parent.right; y: 2; spacing: 8
            Segment { tall: 30; visible: view.page === 1 && !view.query; cfg: view.cfg; value: view.wallTab; onPicked: v => view.wallTab = v; model: [[L.t("Галерея"), 0], [L.t("Переходи"), 1]] }
            Segment { tall: 30; visible: view.page === 12 && !view.query; cfg: view.cfg; value: view.looksTab; onPicked: v => { view.looksTab = v; if (v === 3) view.changed("_site", false) } model: [[L.t("Робочий стіл"), 0], [L.t("Екран блокування"), 1], [L.t("Збережені"), 2], [L.t("Спільнота"), 3]] }
            Segment { tall: 30; visible: view.page === 15 && !view.query; cfg: view.cfg; value: view.dockTab; onPicked: v => view.dockTab = v; model: [[L.t("Вигляд"), 0], [L.t("Програми"), 1]] }
            Segment { tall: 30; visible: view.page === 0 && !view.query; cfg: view.cfg; value: view.filter; onPicked: v => view.filter = v; model: [[L.t("Усі"), 0], [L.t("Темні"), 1], [L.t("Світлі"), 2]] }
            Rectangle {
                width: 38; height: 38; radius: 19; color: Theme.fade(close.containsMouse ? 0.16 : 0.08)
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                T { anchors.centerIn: parent; text: "✕"; font.pixelSize: 15; rotation: close.containsMouse ? 90 : 0; Behavior on rotation { NumberAnimation { duration: 300 * Load.k; easing.type: Load.back } } }
                MouseArea { id: close; anchors.fill: parent; hoverEnabled: true; onClicked: view.closeRequested() }
            }
        }

        // ── живий приклад ──
        Loader {
            id: sample
            asynchronous: true
            active: view.showPreview
            y: 56; width: 808; height: view.previewTall
            sourceComponent: view.page === 15 ? dockPreview : view.page === 4 ? menuPreview : view.page === 7 ? otherPreview : view.page === 10 ? lockPreview : islandPreview
            Component { id: islandPreview; IslandPreview { cfg: view.cfg; page: view.page } }
            Component { id: menuPreview; MenuPreview { cfg: view.cfg } }
            Component { id: otherPreview; SettingsPreview { cfg: view.cfg } }
            Component { id: lockPreview; LockPreview { cfg: view.cfg } }
            Component { id: dockPreview; DockPreview { cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) } }
        }

        // ── пункти ──
        Flickable {
            id: list
            y: view.bodyY - 10; width: 808; height: parent.height - y; clip: true; boundsBehavior: Flickable.StopAtBounds
            visible: view.rows.length > 0 && !(view.page === 20 && view.query === "" && cursors.ai)      // рядки про твій курсор
            contentHeight: col.height + 14
            // список перебудовується лише коли справді змінились пункти, а не значення
            property string sig: JSON.stringify(view.rows)
            property var steady: []
            property string place       // сторінка чи пошук, для яких складено список
            readonly property string here: view.query + "/" + view.page + "/" + view.looksTab
            function uid(o) { return o.type + "/" + o.p + "/" + (o.key ?? "") + "/" + (o.index ?? "") + "/" + o.title }
            onSigChanged: if (place !== here || bricks.count < steady.length || !fold()) renew()
            property var book: ({})     // пункт за його uid
            function learn(l) { const b = Object.assign({}, book); for (const o of l) b[uid(o)] = o; book = b }
            Timer { id: glide; interval: 420 }
            // розгорнули підпункти, а вони нижче за край: підʼїжджаємо
            Connections { target: SettingsKit; function onOpenedChanged() { if (SettingsKit.latest) reach.restart() } }
            Timer {
                id: reach; interval: 120
                onTriggered: {
                    let top = -1, low = 0
                    for (const r of col.children) { if (!r.row || r.row.p !== view.page) continue
                        if (SettingsKit.id(r.row) === SettingsKit.latest && !r.row.of) top = r.y
                        else if (r.row.of && r.row.p + "/" + r.row.of === SettingsKit.latest) low = Math.max(low, r.y + r.height) }
                    const to = Math.min(top, low + 34 - list.height, list.contentHeight - list.height)
                    if (top >= 0 && to > list.contentY) { ride.to = to; ride.restart() }
                }
            }
            NumberAnimation { id: ride; target: list; property: "contentY"; duration: 320 * Load.k; easing.type: Easing.OutCubic }
            // увімкнули чи вимкнули щось, і підлеглі пункти з'являються або зникають, а решта лишається на місці
            function fold() {
                const now = view.rows, want = now.map(uid), had = steady.map(uid)
                if (want.join() === had.join()) { learn(now); steady = now; return true }
                const keep = had.filter(x => want.indexOf(x) >= 0)
                if (!keep.length || want.filter(x => had.indexOf(x) >= 0).join() !== keep.join()) return false
                glide.restart(); learn(now)
                for (let i = had.length - 1; i >= 0; i--) if (want.indexOf(had[i]) < 0) { bricks.remove(i); had.splice(i, 1) }
                for (let i = 0; i < want.length; i++) if (had[i] !== want[i]) { had.splice(i, 0, want[i]); bricks.insert(i, { u: want[i] }) }
                steady = now
                return true
            }
            Component.onCompleted: renew()
            // по кілька рядків за кадр: уся сторінка разом зупиняла рух на десяту секунди
            function renew() { bricks.clear(); place = here; book = {}; steady = view.rows; learn(steady); contentY = 0; lay() }
            function lay() { for (let i = 0; i < 2 && bricks.count < steady.length; i++) bricks.append({ u: uid(steady[bricks.count]) }) }
            ListModel { id: bricks }
            FrameAnimation { running: bricks.count < list.steady.length; onTriggered: list.lay() }
            Column {
                id: col
                y: list.steady[0]?.type === "head" ? -2 : 10; width: 808; spacing: 2
                move: Transition { enabled: glide.running; NumberAnimation { property: "y"; duration: 300; easing.type: Easing.OutCubic } }
                Repeater {
                    model: bricks
                    SettingRow {
                        required property string u
                        readonly property var row: list.book[u] ?? ({})
                        cfg: view.cfg; o: row
                        first: index === 0 || list.steady[index - 1]?.type === "head"
                        last: index === list.steady.length - 1 || list.steady[index + 1]?.type === "head"
                        from: view.query ? SettingsKit.pages[row.p]?.[1] ?? "" : ""
                        onChanged: (k, v) => view.changed(k, v)
                    }
                }
            }
        }

        CursorPage { id: cursors; y: 56; width: 808; visible: view.query === "" && view.page === 20; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        // присет міг доїхати, коли людина вже на іншій сторінці
        Connections { target: Shared; function onReady(look) { Shared.found = null; view.changed("_lookWear", look) } }
        Loader { active: view.showShared; y: view.bodyY; width: 808; height: parent.height - y; sourceComponent: SharedPage { cfg: view.cfg; desk: view.desk; onChanged: (k, v) => view.changed(k, v) } }
        LooksPage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showLooks; cfg: view.cfg; desk: view.desk; lock: view.looksTab === 1; onChanged: (k, v) => view.changed(k, v) }
        BindsView { id: binds; onLeave: view.closeRequested(); y: view.bodyY; width: 808; height: parent.height - y; cfg: view.cfg; visible: view.page === 13 && view.query === "" }
        DockPicker { id: picker; y: view.bodyY; width: 808; height: parent.height - y; visible: view.showPicker; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        ThemesView { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showThemes; cfg: view.cfg; themes: view.shownThemes; query: view.query; onPicked: t => view.picked(t); onMatugen: view.changed("_matugen", true); onTint: what => view.changed("_tint", what); onAuto: on => view.changed("_autoTheme", on) }
        WallPage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showWalls; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        GuidePage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.query === "" && view.page === 16; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        UpdatePage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.query === "" && view.page === 17; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        AddonsPage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showAddons; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        ProfilePage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showProfile; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        // рядки м'яко тануть біля краю, а не ріжуться навпіл
        component Edge: Rectangle {
            property var of
            property bool low: true
            x: 0; width: 808; height: 26; visible: opacity > 0; y: low ? of.y + of.height - height : of.y
            opacity: of.visible && !(low ? of.atYEnd : of.atYBeginning) ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 * Load.k } }
            gradient: Gradient { GradientStop { position: low ? 0 : 1; color: Qt.alpha(Theme.bg, 0) } GradientStop { position: low ? 1 : 0; color: Theme.bg } }
        }
        Edge { of: list } Edge { of: list; low: false } Edge { of: binds } Edge { of: binds; low: false }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; y: 300; spacing: 12
            visible: view.query !== "" && view.rows.length === 0 && view.shownThemes.length === 0
            Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 44; height: 44; name: "search"; opacity: 0.4 }
            T { text: L.t("Нічого не знайдено"); font.pixelSize: 15; opacity: 0.6 }
        }
    }
}
