import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// вкладка «Нотатки»: список зліва, текст справа. Зберігається саме, у теці стану, не в проєкті
Item {
    id: n
    property var cfg
    width: 880; height: 300
    property var list: []       // { id, text }
    property real cur: 0        // id відкритої нотатки (час створення, в int не влазить)
    readonly property var note: list.find(x => x.id === cur) ?? null
    readonly property bool typing: edit.activeFocus

    function pick(id) { cur = id; edit.text = note?.text ?? "" }
    function add() {
        const id = Date.now()
        list = [{ id: id, text: "" }].concat(list); pick(id); edit.forceActiveFocus(); saver.restart()
    }
    function drop() {
        list = list.filter(x => x.id !== cur); pick(list[0]?.id ?? 0); saver.restart()
    }
    function write(t) {
        if (!note || note.text === t) return
        list = list.map(x => x.id === cur ? { id: x.id, text: t } : x); saver.restart()
    }
    function save() { saver.stop(); store.setText(JSON.stringify(list)) }
    onVisibleChanged: if (!visible && saver.running) save()
    Component.onCompleted: {
        try { const l = JSON.parse(store.text()); if (Array.isArray(l)) list = l } catch (e) {}
        pick(list[0]?.id ?? 0)
    }
    FileView { id: store; path: Quickshell.statePath("memo.json"); blockLoading: true; printErrors: false }
    Timer { id: saver; interval: 500; onTriggered: n.save() }

    Rectangle {
        width: 270; height: 300; radius: 24; color: Theme.fade(0.055)
        Btn { x: 12; y: 12; width: 246; cfg: n.cfg; on: true; label: L.t("+  Нова нотатка"); onClicked: n.add() }
        ListView {
            x: 12; y: 56; width: 246; height: 232; clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
            // лише id: інакше список перебудовувався б на кожній літері
            model: n.list.length
            delegate: Rectangle {
                id: row
                required property int index
                readonly property var it: n.list[index]
                readonly property bool sel: it?.id === n.cur
                width: 246; height: 40; radius: 14
                color: sel ? Qt.alpha(n.cfg.color1, 0.28) : m.containsMouse ? Theme.fade(0.1) : "transparent"
                Behavior on color { ColorAnimation { duration: 160 } }
                T { x: 14; width: 218; anchors.verticalCenter: parent.verticalCenter; text: (row.it?.text ?? "").trim().split("\n")[0] || L.t("Порожня нотатка"); opacity: (row.it?.text ?? "").trim() ? 1 : 0.5; font.bold: row.sel }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); n.pick(row.it.id); edit.forceActiveFocus() } }
            }
        }
    }

    Rectangle {
        x: 282; width: 598; height: 300; radius: 24; color: Theme.fade(0.055)
        border { width: edit.activeFocus ? 2 : 0; color: n.cfg.color1 }
        transform: Appear { side: true; from: 30; key: n.cur }
        Flickable {
            id: flick
            visible: !!n.note
            x: 18; y: 16; width: 562; height: 226; clip: true; boundsBehavior: Flickable.StopAtBounds
            contentHeight: Math.max(height, edit.contentHeight)
            MouseArea { width: flick.width; height: flick.contentHeight; onClicked: edit.forceActiveFocus() }
            TextEdit {
                KeySound {}
                id: edit
                width: flick.width; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                color: Theme.text; font.pixelSize: 15; selectionColor: n.cfg.color1; selectedTextColor: Theme.bg
                onTextChanged: n.write(text)
                // рядок із курсором завжди на виду
                onCursorRectangleChanged: {
                    const r = cursorRectangle
                    if (r.y < flick.contentY) flick.contentY = r.y
                    else if (r.y + r.height > flick.contentY + flick.height) flick.contentY = r.y + r.height - flick.height
                }
                T { visible: edit.text === ""; text: L.t("Пиши тут…"); font.pixelSize: 15; opacity: 0.4 }
            }
        }
        T { visible: !!n.note; x: 18; y: 265; text: L.t("Зберігається саме"); font.pixelSize: 11; opacity: 0.45 }
        Btn { visible: !!n.note; cfg: n.cfg; icon: "trash"; anchors.right: parent.right; anchors.rightMargin: 12; y: 254; onClicked: n.drop() }
        Column {
            visible: !n.note; anchors.centerIn: parent; spacing: 10
            Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40; name: "clip"; opacity: 0.4 }
            T { text: L.t("Ще немає нотаток"); font.pixelSize: 15; opacity: 0.6 }
        }
    }
}
