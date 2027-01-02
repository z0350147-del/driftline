import QtQuick
import qs.qml.core
import qs.qml.widgets

// керування частинами замка: зліва список шарів, над вибраною частиною її кнопки
Item {
    id: e
    property var cfg
    property var parts          // LockParts
    property bool open: false
    property bool away: false        // лівий край зайняла бічна панель
    signal scenePicked(int scene)
    signal leave()              // повернути клавіатуру редактору
    readonly property string id: open ? parts.sel : ""
    readonly property var p: id ? LockKit.part(id) : null
    readonly property var a: id ? parts.at(id) : null
    readonly property bool typing: words.activeFocus
    readonly property color accent: cfg.color1
    function turn(step) {
        const l = p.looks, i = l.findIndex(x => x[0] === LockKit.look(cfg))
        parts.patch(id, { look: l[(i + step + l.length) % l.length][0] })
    }

    // ── шари ──
    Rectangle {
        id: side
        property real k: e.open && !e.away ? 1 : 0
        Behavior on k { NumberAnimation { duration: 420 * Load.k; easing.type: Easing.OutCubic } }
        x: -width + (width + 16) * k; y: Math.max(16, (parent.height - height) / 2); visible: k > 0.01; opacity: e.parts.moving ? 0.12 : 1
        Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
        width: 250; height: col.height + 28; radius: 28; color: "#000000"; border { width: 1; color: "#26ffffff" }
        MouseArea { anchors.fill: parent; onWheel: {} }
        Column {
            id: col
            x: 14; y: 14; width: parent.width - 28; spacing: 4
            Row { spacing: 6; bottomPadding: 8
                Repeater { model: [L.t("Перший екран"), L.t("Пароль")]
                    EditKnob { required property string modelData; required property int index; cfg: e.cfg; label: modelData; on: e.parts.scene === index; onClicked: e.scenePicked(index) } } }
            Repeater {
                model: e.parts.list
                Rectangle {
                    id: row
                    required property string modelData
                    readonly property var q: LockKit.part(modelData)
                    readonly property bool gone: e.parts.at(modelData).hide
                    width: col.width; height: 34; radius: 17
                    color: e.id === modelData ? Qt.alpha(e.accent, 0.25) : rm.containsMouse ? "#1c1c1e" : "transparent"
                    Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: row.q.name; color: "#ffffff"; opacity: row.gone ? 0.4 : 1; font { pixelSize: 13; bold: e.id === row.modelData } }
                    MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); e.parts.sel = row.modelData } }
                    Item {
                        visible: !row.q.need; anchors.right: parent.right; width: 38; height: 34
                        Icon { anchors.centerIn: parent; width: 18; height: 18; name: "eye"; tint: row.gone ? "#ffffff" : e.accent; opacity: row.gone ? 0.35 : 1 }
                        MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); e.parts.patch(row.modelData, { hide: !row.gone }) } }
                    }
                }
            }
            Item { width: 1; height: 4 }
            EditKnob { cfg: e.cfg; label: L.t("Усе як було"); onClicked: { e.parts.sel = ""; e.parts.commit({}) } }
        }
    }

    // ── кнопки вибраної частини ──
    Rectangle {
        id: bar
        visible: !!e.a && !e.parts.moving
        readonly property real edge: e.a ? e.a.y - e.a.h * e.a.k / 2 : 0
        width: tools.width + 16; height: e.p?.words ? 96 : 52; radius: 26; color: "#000000"; border { width: 1; color: "#26ffffff" }
        x: e.a ? Math.max(10, Math.min(e.width - width - 10, e.a.x - width / 2)) : 0
        y: e.a ? edge > height + 60 ? edge - height - 18 : Math.min(e.height - height - 16, edge + e.a.h * e.a.k + 20) : 0
        MouseArea { anchors.fill: parent }
        Row {
            id: tools
            x: 8; y: 8; spacing: 6
            EditKnob { visible: !!e.p?.looks; cfg: e.cfg; label: "‹"; tip: L.t("Інший вигляд"); onClicked: e.turn(-1) }
            Item { width: Math.max(96, nm.implicitWidth + 16); height: 36
                Text { id: nm; anchors.centerIn: parent; color: "#ffffff"; font { pixelSize: 13; bold: true }
                    text: e.p?.looks ? e.p.looks.find(l => l[0] === LockKit.look(e.cfg))?.[1] ?? "" : e.p?.name ?? "" } }
            EditKnob { visible: !!e.p?.looks; cfg: e.cfg; label: "›"; tip: L.t("Інший вигляд"); onClicked: e.turn(1) }
            EditKnob { visible: !e.p?.tall; cfg: e.cfg; label: "−"; tip: L.t("Менше"); onClicked: e.parts.resize(e.id, e.a.my - 0.1) }
            Text { visible: !e.p?.tall; width: 44; height: 36; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: Math.round((e.a?.my ?? 1) * 100) + "%"; color: "#ffffff"; font.pixelSize: 13 }
            EditKnob { visible: !e.p?.tall; cfg: e.cfg; label: "+"; tip: L.t("Більше"); onClicked: e.parts.resize(e.id, e.a.my + 0.1) }
            EditKnob { visible: !!e.p?.paint; cfg: e.cfg; dot: LockKit.ink(e.a?.paint ?? 0, e.accent); tip: L.t("Колір"); onClicked: e.parts.patch(e.id, { paint: (e.a.paint + 1) % 3 }) }
            EditKnob { visible: !e.p?.tall; cfg: e.cfg; icon: "island"; tip: L.t("По центру"); onClicked: e.parts.put(e.id, e.parts.width / 2, e.a.y) }
            EditKnob { cfg: e.cfg; icon: "back"; tip: L.t("Як було"); onClicked: { words.text = ""; words.dirty = false; e.parts.patch(e.id, { x: undefined, y: undefined, k: undefined, hide: undefined, paint: undefined, look: undefined, text: undefined }) } }
            EditKnob { visible: !!e.p && !e.p.need; cfg: e.cfg; icon: "eye"; on: !e.a?.hide; tip: e.a?.hide ? L.t("Показати") : L.t("Сховати"); onClicked: e.parts.patch(e.id, { hide: !e.a.hide }) }
        }
        Rectangle {
            visible: !!e.p?.words; x: 8; y: 50; width: parent.width - 16; height: 38; radius: 19; color: "#1c1c1e"
            TextInput {
                font.family: Theme.face
                KeySound {}
                id: words
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; color: "#ffffff"; font.pixelSize: 14; maximumLength: 80; selectByMouse: true
                readonly property string who: e.p?.words ? e.id : ""
                property string mine: ""        // чий текст зараз у полі
                property bool dirty: false      // писали руками: лише тоді зберігаємо
                onWhoChanged: { save(); mine = who; text = who ? e.parts.at(who).text : "" }
                onTextEdited: { dirty = true; later.restart() }
                onAccepted: { save(); e.leave() }
                Keys.onEscapePressed: { save(); e.leave() }
                function save() { later.stop(); if (!dirty) return; dirty = false; if (mine && text !== e.parts.at(mine).text) e.parts.patch(mine, { text: text || undefined }) }
                Timer { id: later; interval: 500; onTriggered: words.save() }
                Text { visible: !words.text; anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight; text: e.p?.words ?? ""; color: "#80ffffff"; font.pixelSize: 14 }
            }
        }
    }
}
