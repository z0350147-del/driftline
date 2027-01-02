import Quickshell
import QtQuick
import qs.qml.core

// додати або прибрати програми й свої кнопки
Item {
    id: p
    property var cfg
    signal changed(string key, var value)

    DockLib { id: lib }
    readonly property var chosen: { DesktopEntries.applications.values; return lib.pinned(cfg.dockApps) }
    property var order: []
    onVisibleChanged: if (visible) order = chosen
    Component.onCompleted: order = chosen
    readonly property var found: {
        const q = search.text.trim().toLowerCase()
        // спершу те, що вже в доку (разом зі своїми кнопками), потім решта за абеткою
        const mine = order.map(k => lib.entryFor(k)).filter(a => a)
        const rest = Array.from(DesktopEntries.applications.values)
            .filter(a => order.indexOf(a.id) < 0)
            .sort((a, b) => a.name.localeCompare(b.name))
        return mine.concat(rest).filter(a => !q || a.name.toLowerCase().includes(q))
    }
    function type(text) { search.forceActiveFocus(); search.text += text; Sfx.key(false) }
    function toggle(id) {
        changed("dockApps", chosen.indexOf(id) >= 0 ? chosen.filter(x => x !== id) : chosen.concat(id))
    }
    function addCustom() {
        const n = name.text.trim().replace(/\|/g, " "), c = command.text.trim()
        if (!n || !c) return
        changed("dockApps", chosen.concat("cmd:" + n + "|" + c))
        name.text = ""; command.text = ""
        order = chosen
    }

    component Field: Rectangle {
        id: f
        property alias input: ti
        property string hint
        height: 36; radius: 12
        color: Theme.fade(ti.activeFocus ? 0.14 : 0.08)
        border { width: ti.activeFocus ? 2 : 0; color: p.cfg.color1 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: ti.forceActiveFocus() }
        TextInput {
            font.family: Theme.face
            KeySound {}
            id: ti
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
            color: Theme.text; font.pixelSize: 13
        }
        T { x: 14; anchors.verticalCenter: parent.verticalCenter; visible: !ti.text; text: f.hint; opacity: 0.45 }
    }

    Field { id: searchBox; width: parent.width; hint: L.t("Знайти програму") }
    readonly property alias search: searchBox.input

    GridView {
        y: 46; width: parent.width + 8; height: parent.height - y - 56; clip: true
        cellWidth: 101; cellHeight: 92
        model: p.found
        delegate: Item {
            id: cell
            required property var modelData
            readonly property bool on: p.chosen.indexOf(modelData.id) >= 0
            width: 101; height: 92
            Rectangle {
                anchors.fill: parent; anchors.margins: 4; radius: 14
                color: cell.on ? Qt.alpha(p.cfg.color1, 0.28) : Theme.fade(area.containsMouse ? 0.14 : 0.05)
                border { width: cell.on ? 2 : 0; color: p.cfg.color1 }
                scale: area.pressed ? 0.92 : 1
                Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
                Image { anchors.horizontalCenter: parent.horizontalCenter; y: 10; width: 36; height: 36; sourceSize: Qt.size(72, 72); asynchronous: true; source: Quickshell.iconPath(cell.modelData.icon, "application-x-executable") }
                T { x: 6; y: 56; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; text: cell.modelData.name; font.pixelSize: 11 }
                T { anchors.right: parent.right; anchors.rightMargin: 7; y: 4; visible: cell.on; text: area.containsMouse ? "✕" : "✓"; color: p.cfg.color1; font.bold: true }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.toggle(cell.modelData.id) } }
            }
        }
    }

    // своя кнопка: сайт або команда
    Row {
        y: parent.height - 44; spacing: 8
        Field { id: nameBox; width: 200; hint: L.t("Назва: YouTube") }
        Field { id: commandBox; width: 470; hint: L.t("Посилання https://… або команда") }
        Rectangle {
            width: 122; height: 36; radius: 18; color: p.cfg.color1
            opacity: name.text && command.text ? 1 : 0.45
            T { anchors.centerIn: parent; text: L.t("Додати"); color: Theme.bg; font.bold: true }
            MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); p.addCustom() } }
        }
    }
    readonly property alias name: nameBox.input
    readonly property alias command: commandBox.input
    Connections { target: p.name; function onAccepted() { p.addCustom() } }
    Connections { target: p.command; function onAccepted() { p.addCustom() } }
}
