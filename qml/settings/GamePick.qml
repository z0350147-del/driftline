import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// програми, які людина сама назвала іграми, і кнопка, щоб додати ще: пошук по всіх встановлених
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    property bool open: false
    readonly property var marked: Array.from(cfg.gameApps ?? [])
    readonly property real chips: 62 + flow.height
    property real room: open ? 346 : 0
    Behavior on room { NumberAnimation { duration: 340 * Load.k; easing.type: Easing.OutCubic } }
    readonly property real tall: chips + room + 16
    width: 776; height: tall

    function entry(id) { return DesktopEntries.applications.values.find(a => a.id.toLowerCase() === id) ?? DesktopEntries.heuristicLookup(id) }
    // відкриті зараз: назвою ярлика, а коли його нема, то назвою вікна
    readonly property var running: {
        const l = []
        for (const t of ToplevelManager.toplevels.values) {
            const raw = String(t.appId ?? ""); if (!raw || /quickshell/i.test(raw)) continue
            const id = (DesktopEntries.heuristicLookup(raw)?.id ?? raw).toLowerCase(); if (l.indexOf(id) < 0) l.push(id)
        }
        return l
    }
    readonly property var found: {
        if (!open && room === 0) return []
        const q = find.text.trim().toLowerCase(), all = Array.from(DesktopEntries.applications.values).map(a => ({ id: a.id.toLowerCase(), name: a.name, icon: a.icon }))
        for (const id of running) if (!all.some(a => a.id === id)) all.push({ id: id, name: id, icon: id })
        const up = a => running.indexOf(a.id) >= 0 ? 0 : 1
        return all.filter(a => !q || a.name.toLowerCase().includes(q) || a.id.includes(q)).sort((a, b) => up(a) - up(b) || a.name.localeCompare(b.name))
    }
    function flip(id) { const had = marked.indexOf(id) >= 0; Sfx.play(had ? "off" : "on"); changed("gameApps", had ? marked.filter(x => x !== id) : marked.concat(id)) }
    function show(v) { open = v; if (v) { find.text = ""; find.forceActiveFocus(); reach.start() } }

    // список відкривається вниз: підʼїжджаємо, щоб його було видно
    Timer {
        id: reach; interval: 360 * Load.k + 20
        onTriggered: {
            let f = p.parent; while (f && f.contentY === undefined) f = f.parent
            if (!f) return
            const low = p.mapToItem(f.contentItem, 0, p.tall).y + 12, to = Math.min(f.contentHeight - f.height, Math.max(f.contentY, low - f.height))
            if (to > f.contentY) { ride.target = f; ride.to = to; ride.start() }
        }
    }
    NumberAnimation { id: ride; property: "contentY"; duration: 320 * Load.k; easing.type: Easing.OutCubic }

    Flow {
        id: flow
        y: 62; width: parent.width; spacing: 8
        move: Transition { NumberAnimation { properties: "x,y"; duration: 260 * Load.k; easing.type: Easing.OutCubic } }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 * Load.k } }
        Repeater {
            model: ScriptModel { values: p.marked }
            Rectangle {
                id: f
                required property string modelData
                readonly property var app: p.entry(modelData)
                width: Math.min(260, name.implicitWidth + 82); height: 38; radius: 19
                color: p.cfg.color1
                scale: m.pressed ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                AppIcon { x: 9; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; icon: f.app?.icon ?? f.modelData }
                T { id: name; x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 76; elide: Text.ElideRight; text: f.app?.name ?? f.modelData; color: Theme.bg }
                Rectangle {
                    anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter } width: 24; height: 24; radius: 12
                    color: Qt.alpha(Theme.bg, m.containsMouse ? 0.25 : 0); Behavior on color { ColorAnimation { duration: 160 } }
                    Icon { anchors.centerIn: parent; width: 13; height: 13; name: "x"; tint: Theme.bg }
                    MouseArea { id: m; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.flip(f.modelData) }
                }
            }
        }
        Btn { height: 38; cfg: p.cfg; on: !p.marked.length || p.open; icon: p.open ? "check" : "plus"; label: p.open ? L.t("Готово") : L.t("Додати програму"); onClicked: p.show(!p.open) }
    }

    Item {
        y: p.chips + 12; width: parent.width; height: Math.max(0, p.room - 12); clip: true; visible: height > 0; opacity: p.room / 346
        Rectangle {
            width: parent.width; height: 36; radius: 12; color: Theme.fade(find.activeFocus ? 0.14 : 0.08); border { width: find.activeFocus ? 2 : 0; color: p.cfg.color1 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: find.forceActiveFocus() }
            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "search"; opacity: 0.6 }
            TextInput {
                id: find
                KeySound {}
                anchors.fill: parent; anchors.leftMargin: 38; anchors.rightMargin: 14; verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
                color: Theme.text; font { family: Theme.face; pixelSize: 13 }
                Keys.onEscapePressed: p.show(false)
                onAccepted: if (text.trim() && p.found.length) p.flip(p.found[0].id)
            }
            T { x: 38; anchors.verticalCenter: parent.verticalCenter; visible: !find.text; text: L.t("Знайти програму"); opacity: 0.45 }
        }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 120; visible: p.open && !p.found.length; text: L.t("Нічого не знайдено"); opacity: 0.5 }
        GridView {
            y: 46; width: parent.width + 8; height: 288; clip: true; cellWidth: 112; cellHeight: 96; boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: p.found; objectProp: "id" }
            delegate: Item {
                id: cell
                required property var modelData
                readonly property bool on: p.marked.indexOf(modelData.id) >= 0
                readonly property bool up: p.running.indexOf(modelData.id) >= 0
                width: 112; height: 96
                Rectangle {
                    anchors { fill: parent; rightMargin: 8; bottomMargin: 8 } radius: 14
                    color: cell.on ? Qt.alpha(p.cfg.color1, 0.28) : Theme.fade(area.containsMouse ? 0.14 : 0.05)
                    border { width: cell.on ? 2 : 0; color: p.cfg.color1 }
                    scale: area.pressed ? 0.94 : 1
                    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                    Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
                    Image { anchors.horizontalCenter: parent.horizontalCenter; y: 9; width: 34; height: 34; sourceSize: Qt.size(72, 72); asynchronous: true; source: Quickshell.iconPath(cell.modelData.icon, "application-x-executable") }
                    T { x: 6; y: 49; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: cell.modelData.name; font.pixelSize: 11 }
                    T { x: 6; y: 66; width: parent.width - 12; visible: cell.up; horizontalAlignment: Text.AlignHCenter; text: L.t("відкрита"); font.pixelSize: 10; color: p.cfg.color1 }
                    Icon { anchors { right: parent.right; top: parent.top; margins: 7 } width: 14; height: 14; name: "check"; tint: p.cfg.color1; scale: cell.on ? 1 : 0; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } } }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.flip(cell.modelData.id) }
                }
            }
        }
    }
}
