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
    width: 1092; height: 796; radius: 32
    color: Theme.bg
    border { width: 1; color: Theme.fade(0.14) }

    readonly property string query: side.text.trim().toLowerCase()
    readonly property var options: SettingsKit.options
    readonly property var found: !query ? [] : options.filter(o => o.type !== "head" && [o.title, o.sub ?? "", SettingsKit.pages[o.p][1]].concat((o.choices ?? []).map(c => c[0])).some(t => String(t).toLowerCase().includes(query)))
    readonly property var counts: found.reduce((m, o) => { m[o.p] = (m[o.p] ?? 0) + 1; return m }, {})
    readonly property var presets: page === 12 && looksTab === 2 ? (cfg.presets ?? []).map((p, i) => ({ type: "saved", title: p.name, sub: p.data.matugen ? L.t("Кольори зі шпалери") : L.t("Свої кольори"), index: i, look: [p.data.wallpaper, p.data.background, p.data.color1, p.data.textColor] })) : []
    readonly property var rows: found.length ? found : query || page === 0 || page === 16 || page === 17 || page === 22 || (page === 1 && wallTab === 0) || (page === 15 && dockTab === 1) || showLooks ? [] : options.filter(o => o.p === page).concat(presets.length ? [{ type: "head", title: L.t("Збережені") }] : [], presets)
    readonly property bool showThemes: rows.length === 0 && (query !== "" || page === 0)
    readonly property bool showAddons: query === "" && page === 22
    readonly property bool showWalls: query === "" && page === 1 && wallTab === 0
    readonly property bool showLooks: query === "" && page === 12 && looksTab < 2
    property int looksTab: 0
    readonly property bool showPicker: query === "" && page === 15 && dockTab === 1
    readonly property bool showProfile: query === "" && page === 14
    property int wallTab: 0
    property int dockTab: 0
    property int filter: 0
    function light(t) { return parseInt(t[1].slice(0, 2), 16) > 128 }
    readonly property var shownThemes: themes.filter(t => (filter === 0 || (filter === 2) === light(t)) && t[0].toLowerCase().includes(query))
    readonly property bool showPreview: query === "" && [2, 3, 4, 7, 10, 15].indexOf(page) >= 0
    readonly property int previewTall: page === 4 ? 254 : 160      // меню вище за острів
    readonly property int bodyY: showPreview ? 84 + previewTall : page === 20 && query === "" ? 76 + cursors.tall : 68
    function reset() { side.text = "" }
    function go(p) { reset(); if (p !== page) page = p; forceActiveFocus() }
    function step(n) { const o = SettingsKit.order; go(o[(o.indexOf(page) + n + o.length) % o.length]) }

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
        cfg: view.cfg; page: view.page; counts: view.counts
        onGo: p => view.go(p)
        onClosed: view.closeRequested()
    }

    Item {
        id: main
        x: 260; y: 20; width: 808; height: view.height - 36
        transform: Translate { id: slideIn }
        // сторінка приїжджає з того боку, куди рухаєшся меню
        ParallelAnimation {
            id: enter
            property int dir: 1
            NumberAnimation { target: main; property: "opacity"; from: 0; to: 1; duration: 260 }
            NumberAnimation { target: slideIn; property: "y"; from: 34 * enter.dir; to: 0; duration: Math.max(260, view.cfg.animationMs); easing.type: Easing.OutCubic }
        }
        Connections { target: view; function onPageChanged() { const o = SettingsKit.order; enter.dir = o.indexOf(view.page) >= o.indexOf(view.was) ? 1 : -1; view.was = view.page; enter.restart() } }

        // ── заголовок ──
        Rectangle {
            width: 46; height: 46; radius: 16; color: view.cfg.color1
            Icon { id: badge; anchors.centerIn: parent; width: 24; height: 24; name: view.query ? "search" : SettingsKit.pages[view.page][0]; tint: Theme.bg; onNameChanged: nod.restart() }
            SequentialAnimation { id: nod
                NumberAnimation { target: badge; property: "rotation"; from: -28; to: 0; duration: 620; easing.type: Easing.OutElastic } }
        }
        T { x: 60; y: 1; text: view.query ? L.t("Пошук") : SettingsKit.pages[view.page][1]; font { pixelSize: 23; bold: true } }
        T { x: 60; y: 31; text: view.query ? (view.found.length ? L.t("Знайдено: ") + view.found.length : view.shownThemes.length ? L.t("Знайдено тем: ") + view.shownThemes.length : L.t("Спробуй інше слово")) : SettingsKit.pages[view.page][2]; opacity: 0.55 }
        Row {
            anchors.right: parent.right; y: 2; spacing: 10
            Segment { visible: view.page === 1 && !view.query; cfg: view.cfg; value: view.wallTab; onPicked: v => view.wallTab = v; model: [[L.t("Галерея"), 0], [L.t("Переходи"), 1]] }
            Segment { visible: view.page === 12 && !view.query; cfg: view.cfg; value: view.looksTab; onPicked: v => view.looksTab = v; model: [[L.t("Робочий стіл"), 0], [L.t("Екран блокування"), 1], [L.t("Збережені"), 2]] }
            Segment { visible: view.page === 15 && !view.query; cfg: view.cfg; value: view.dockTab; onPicked: v => view.dockTab = v; model: [[L.t("Вигляд"), 0], [L.t("Програми"), 1]] }
            Segment { visible: view.page === 0 && !view.query; cfg: view.cfg; value: view.filter; onPicked: v => view.filter = v; model: [[L.t("Усі"), 0], [L.t("Темні"), 1], [L.t("Світлі"), 2]] }
            Rectangle {
                width: 42; height: 42; radius: 21; color: Theme.fade(close.containsMouse ? 0.16 : 0.08)
                Behavior on color { ColorAnimation { duration: 160 } }
                T { anchors.centerIn: parent; text: "✕"; font.pixelSize: 15; rotation: close.containsMouse ? 90 : 0; Behavior on rotation { NumberAnimation { duration: 300; easing.type: Easing.OutBack } } }
                MouseArea { id: close; anchors.fill: parent; hoverEnabled: true; onClicked: view.closeRequested() }
            }
        }

        // ── живий приклад ──
        Loader {
            active: view.showPreview
            y: 68; width: 808; height: view.previewTall
            sourceComponent: view.page === 15 ? dockPreview : view.page === 4 ? menuPreview : view.page === 7 || view.page === 10 ? otherPreview : islandPreview
            Component { id: islandPreview; IslandPreview { cfg: view.cfg; page: view.page } }
            Component { id: menuPreview; MenuPreview { cfg: view.cfg } }
            Component { id: otherPreview; SettingsPreview { cfg: view.cfg; page: view.page } }
            Component { id: dockPreview; DockPreview { cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) } }
        }

        // ── пункти ──
        Flickable {
            id: list
            y: view.bodyY - 10; width: 808; height: parent.height - y; clip: true; boundsBehavior: Flickable.StopAtBounds
            visible: view.rows.length > 0
            contentHeight: col.height + 14
            // список перебудовується лише коли справді змінились пункти, а не значення
            property string sig: JSON.stringify(view.rows)
            property var steady: []
            onSigChanged: { steady = view.rows; contentY = 0 }
            Component.onCompleted: steady = view.rows
            Column {
                id: col
                y: list.steady[0]?.type === "head" ? -8 : 10; width: 808; spacing: 2
                Repeater {
                    model: list.steady
                    SettingRow {
                        required property var modelData
                        cfg: view.cfg; o: modelData
                        first: index === 0 || list.steady[index - 1]?.type === "head"
                        last: index === list.steady.length - 1 || list.steady[index + 1]?.type === "head"
                        from: view.query ? SettingsKit.pages[modelData.p]?.[1] ?? "" : ""
                        onChanged: (k, v) => view.changed(k, v)
                    }
                }
            }
        }

        CursorPage { id: cursors; y: 68; width: 808; visible: view.query === "" && view.page === 20; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        LooksPage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showLooks; cfg: view.cfg; desk: view.desk; lock: view.looksTab === 1; onChanged: (k, v) => view.changed(k, v) }
        BindsView { y: view.bodyY; width: 808; height: parent.height - y; cfg: view.cfg; visible: view.page === 13 && view.query === "" }
        DockPicker { id: picker; y: view.bodyY; width: 808; height: parent.height - y; visible: view.showPicker; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        ThemesView { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showThemes; cfg: view.cfg; themes: view.shownThemes; query: view.query; onPicked: t => view.picked(t); onMatugen: view.changed("_matugen", true); onTint: what => view.changed("_tint", what); onAuto: on => view.changed("_autoTheme", on) }
        WallPage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showWalls; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        GuidePage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.query === "" && view.page === 16; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        UpdatePage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.query === "" && view.page === 17; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        AddonsPage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showAddons; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        ProfilePage { y: view.bodyY; width: 808; height: parent.height - y; visible: view.showProfile; cfg: view.cfg; onChanged: (k, v) => view.changed(k, v) }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; y: 300; spacing: 12
            visible: view.query !== "" && view.rows.length === 0 && view.shownThemes.length === 0
            Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 44; height: 44; name: "search"; opacity: 0.4 }
            T { text: L.t("Нічого не знайдено"); font.pixelSize: 15; opacity: 0.6 }
        }
    }
}
