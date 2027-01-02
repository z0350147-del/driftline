import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// довідка: зміст із розділами, розділ із прикладом, усі клавіші одним списком
Item {
    id: p
    property var cfg
    property int at: -1             // -1 зміст, далі розділи, останній: усі клавіші
    property int dir: 1
    signal changed(string key, var value)
    readonly property var list: GuideKit.chapters.map(c => {
        // вікнами й столами інший менеджер вікон керує по-своєму: показуємо його справжні клавіші
        const mine = !Wm.hypr && (c.scene === "windows" || c.scene === "spaces") ? real(c.scene === "windows") : null
        return Object.assign({}, c, mine ? { rows: mine, tip: c.scene === "windows" ? ways[Wm.kind] ?? "" : Wm.loose ? L.t("Закладка це місце на полотні. Крапки на острові показують, біля якої ти зараз.") : c.tip, sub: Wm.loose && c.scene === "spaces" ? L.t("Закладки на полотні") : c.sub }
            : { rows: c.rows.filter(r => (!r.own || known[r.own]) && (Wm.hypr || !r.wm || known[r.wm])) })
    })
    readonly property var ways: ({ niri: L.t("Вікна стоять стрічкою вбік, і нове не стискає старих. Гортай її, як довгий аркуш."), sway: L.t("Вікна самі діляться екраном. Напрям поділу можна міняти."), driftwm: L.t("Вікна лежать на безмежному полотні. Рухайся ним, як картою.") })
    property var binds: []
    function real(windows) {
        const kinds = windows ? [["focus", L.t("Перейти до сусіднього")], ["close", L.t("Закрити вікно")], ["float", L.t("Вільне вікно")], ["fullscreen", L.t("На весь екран")], ["move", L.t("Переставити")], ["resize", L.t("Розмір з клавіатури")]]
            : [["workspace", L.t("Перейти на стіл")], ["send", L.t("Перенести вікно на стіл")]]
        const arrows = ["focus", "move", "resize"], r = []
        for (const [kind, name] of kinds) {
            const some = binds.filter(x => x.dispatcher === kind), b = (arrows.indexOf(kind) >= 0 ? some.find(x => x.key.toLowerCase() === "left") : windows ? null : some.find(x => x.key === "1")) ?? some[0]
            if (!b) continue
            const mods = [[64, "SUPER"], [8, "ALT"], [4, "CTRL"], [1, "SHIFT"]].filter(m => b.modmask & m[0]).map(m => m[1]), key = b.key.toLowerCase() === "left" ? "← ↑ ↓ →" : b.key === "1" && !windows ? (Wm.loose ? "1 … 4" : "1 … 9") : b.key.length === 1 ? b.key.toUpperCase() : b.key
            r.push({ k: mods.concat(key).join(" + "), t: name, d: "" })
        }
        return r
    }
    property var known: ({})
    Process {
        running: p.visible; command: Wm.ctl.concat(["binds", "-j"])
        stdout: StdioCollector { onStreamFinished: try { const k = {}; p.binds = JSON.parse(text); for (const x of p.binds) k[x.modmask + "|" + x.key.toLowerCase() + "|" + x.dispatcher.replace(/^.*\(|\)$/g, "")] = true; p.known = k } catch (e) {} }
    }
    readonly property var ch: at >= 0 && at < list.length ? list[at] : null
    readonly property bool all: at === list.length
    readonly property int news: list.findIndex(c => c.fresh)
    function go(n) { dir = n > at ? 1 : -1; at = n; body.contentY = 0; sheet.contentY = 0; move.restart() }
    onVisibleChanged: if (!visible) at = -1
    // клавіші могли змінити в налаштуваннях: показуємо справжні
    property var over: ({})
    function keysOf(r) { return (r.id && over[r.id]) || r.k || "" }
    FileView { path: Quickshell.shellPath("keys.json"); watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { p.over = JSON.parse(text()) } catch (e) {} }

    Item {
        id: stage
        width: parent.width; height: parent.height
        transform: Translate { id: shift }
        ParallelAnimation {
            id: move
            NumberAnimation { target: stage; property: "opacity"; from: 0; to: 1; duration: 260 }
            NumberAnimation { target: shift; property: "x"; from: 60 * p.dir; to: 0; duration: 420; easing.type: Easing.OutCubic }
        }

        // ── зміст ──
        Rectangle {
            id: hero
            visible: p.at < 0 && p.news >= 0; width: 808; height: 76; radius: 26; clip: true; color: Qt.alpha(p.cfg.color1, hm.containsMouse ? 0.3 : 0.2)
            Behavior on color { ColorAnimation { duration: 180 * Load.k } }
            transform: Appear { from: 34; key: p.visible && p.at < 0 }
            scale: hm.pressed ? 0.98 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
            Rectangle { x: 16; y: 15; width: 46; height: 46; radius: 16; color: p.cfg.color1; Icon { anchors.centerIn: parent; width: 24; height: 24; name: "spark"; tint: Theme.bg; rotation: hm.containsMouse ? 90 : 0; Behavior on rotation { NumberAnimation { duration: 420 * Load.k; easing.type: Load.back } } } }
            T { x: 78; y: 15; text: p.list[p.news]?.title ?? ""; font { pixelSize: 18; bold: true } }
            T { x: 78; y: 42; width: 670; text: p.list[p.news]?.sub ?? ""; opacity: 0.7 }
            T { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } text: "›"; color: p.cfg.color1; font { pixelSize: 26; bold: true } }
            MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.go(p.news) } }
        }
        Grid {
            visible: p.at < 0; y: p.news >= 0 ? 86 : 0; columns: 2; spacing: 10
            Repeater {
                model: p.list.filter(c => !c.fresh).concat({ icon: "keys", title: L.t("Усі клавіші"), sub: L.t("Шпаргалка на одній сторінці"), all: true })
                Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    width: 399; height: 132; radius: 26; color: cm.containsMouse ? Theme.fade(0.11) : Theme.fade(0.055); clip: true
                    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                    transform: Appear { from: 34; delay: card.index * 45; key: p.visible && p.at < 0 }
                    scale: cm.pressed ? 0.97 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                    Text { x: parent.width - width - 18; y: -8; text: card.index + 1; color: p.cfg.color1; opacity: cm.containsMouse ? 0.4 : 0.14; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } font { pixelSize: 96; bold: true } }
                    Rectangle { x: 20; y: 20; width: 46; height: 46; radius: 16; color: p.cfg.color1; Icon { anchors.centerIn: parent; width: 24; height: 24; name: card.modelData.icon; tint: Theme.bg; scale: cm.containsMouse ? 1.15 : 1; Behavior on scale { NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } } } }
                    T { x: 20; y: 74; text: card.modelData.title; font { pixelSize: 18; bold: true } }
                    T { x: 20; y: 100; width: 340; text: card.modelData.sub; opacity: 0.6 }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.go(card.modelData.all ? p.list.length : card.index) } }
                }
            }
        }

        // ── шапка розділу ──
        Item {
            id: bar
            visible: p.at >= 0; width: parent.width; height: 42
            Btn { cfg: p.cfg; icon: "back"; label: L.t("Зміст"); anchors.verticalCenter: parent.verticalCenter; onClicked: p.go(-1) }
            T { anchors.centerIn: parent; text: p.all ? L.t("Усі клавіші") : p.ch ? (p.ch.fresh ? "" : (p.at + 1) + ". ") + p.ch.title : ""; font { pixelSize: 18; bold: true } }
            Row {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                Repeater { model: p.list.length + 1; Rectangle { required property int index; anchors.verticalCenter: parent.verticalCenter; width: p.at === index ? 26 : 10; height: 10; radius: 5; color: p.at === index ? p.cfg.color1 : Theme.fade(dm.containsMouse ? 0.4 : 0.18); Behavior on width { NumberAnimation { duration: 280 * Load.k; easing.type: Load.back } } MouseArea { id: dm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: p.go(parent.index) } } }
            }
        }

        // ── розділ ──
        Flickable {
            id: body
            visible: !!p.ch; y: 52; width: parent.width; height: parent.height - y; clip: true; contentHeight: col.height + 12; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: col
                width: 808; spacing: 10
                GuideScene { width: 808; height: 168; cfg: p.cfg; kind: p.ch?.scene ?? "start"; visible: !!p.ch }
                Rectangle {
                    width: 808; height: 50; radius: 18; color: Qt.alpha(p.cfg.color1, 0.14)
                    Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: "star"; tint: p.cfg.color1 }
                    T { x: 50; width: 740; anchors.verticalCenter: parent.verticalCenter; text: p.ch?.tip ?? "" }
                }
                Column {
                    width: 808; spacing: 2
                    Repeater {
                        model: p.ch?.rows ?? []
                        Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool first: index === 0
                            readonly property bool last: index === (p.ch?.rows.length ?? 0) - 1
                            width: 808; height: 60; color: rh.hovered ? Theme.fade(0.1) : Theme.fade(0.055)
                            Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                            topLeftRadius: first ? 20 : 4; topRightRadius: topLeftRadius; bottomLeftRadius: last ? 20 : 4; bottomRightRadius: bottomLeftRadius
                            transform: Appear { from: 22; delay: row.index * 40; key: p.at }
                            HoverHandler { id: rh }
                            KeyCaps { x: 18; anchors.verticalCenter: parent.verticalCenter; cfg: p.cfg; keys: p.keysOf(row.modelData); mouse: row.modelData.m ?? ""; hot: rh.hovered }
                            T { x: 352; y: 11; width: 350; text: row.modelData.t; font { pixelSize: 15; bold: true } color: row.modelData.warn ? "#ff8b96" : Theme.text }
                            T { x: 352; y: 33; width: 350; text: row.modelData.d; font.pixelSize: 12; opacity: 0.6 }
                            Btn { visible: !!row.modelData.run; cfg: p.cfg; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; label: L.t("Показати"); on: rh.hovered; onClicked: p.changed("_run", row.modelData.run) }
                        }
                    }
                }
                Item {
                    width: 808; height: 44
                    Btn { cfg: p.cfg; visible: p.at > 0; label: "‹  " + (p.list[p.at - 1]?.title ?? ""); anchors.verticalCenter: parent.verticalCenter; onClicked: p.go(p.at - 1) }
                    Btn { cfg: p.cfg; on: true; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; label: L.t("Далі: ") + (p.list[p.at + 1]?.title ?? L.t("Усі клавіші")) + "  ›"; onClicked: p.go(p.at + 1) }
                }
            }
        }

        // ── усі клавіші двома стовпчиками ──
        Flickable {
            id: sheet
            visible: p.all; y: 52; width: parent.width; height: parent.height - y; clip: true; contentHeight: cols.height + 12; boundsBehavior: Flickable.StopAtBounds
            Row {
                id: cols
                spacing: 12
                Repeater {
                    model: [[0, 1, 4, 5], [2, 3, 6]]
                    Column {
                        id: half
                        required property var modelData
                        width: 398; spacing: 12
                        Repeater {
                            model: half.modelData
                            Rectangle {
                                id: blk
                                required property int modelData
                                readonly property var c: p.list[modelData]
                                readonly property var rows: c.rows.filter(r => r.k)
                                width: 398; height: 48 + rows.length * 52; radius: 22; color: Theme.fade(0.055)
                                Icon { x: 18; y: 15; width: 18; height: 18; name: blk.c.icon; tint: p.cfg.color1 }
                                T { x: 44; y: 15; text: blk.c.title; font { pixelSize: 14; bold: true } color: p.cfg.color1 }
                                MouseArea { width: parent.width; height: 44; onClicked: { Sfx.pick(); p.go(blk.modelData) } }
                                Repeater {
                                    model: blk.rows
                                    Item {
                                        id: kr
                                        required property var modelData
                                        required property int index
                                        x: 18; y: 44 + index * 52; width: 362; height: 50
                                        T { text: kr.modelData.t; opacity: 0.8; width: 362; font.pixelSize: 12 }
                                        KeyCaps { y: 18; size: 10; cfg: p.cfg; keys: p.keysOf(kr.modelData); mouse: kr.modelData.m ?? "" }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
