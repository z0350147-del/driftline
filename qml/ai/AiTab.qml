import Quickshell
import QtQuick
import qs.qml.core

// вкладка «ШІ»: розмови зліва, чат справа; без ключа спершу підключення
Item {
    id: n
    property var cfg
    property var s
    width: 880; height: 380
    property bool setup: false
    readonly property bool joining: setup || !Ai.ready
    readonly property bool typing: edit.activeFocus || keys.typing
    function land() { if (visible && !joining) edit.forceActiveFocus() }
    onVisibleChanged: if (visible) { setup = false; Qt.callLater(land); foot.snap() }
    Connections { target: n.s; function onOpenChanged() { if (n.s.open) Qt.callLater(n.land) } }
    onJoiningChanged: Qt.callLater(land)

    // ── розмови ──
    // клац повз кнопки не має закривати меню посеред розмови
    MouseArea { anchors.fill: parent; onClicked: if (!n.joining) edit.forceActiveFocus() }
    Rectangle {
        width: 230; height: n.height; radius: 24; color: Theme.fade(0.055)
        Btn { x: 12; y: 12; width: 206; cfg: n.cfg; on: true; label: L.t("+  Нова розмова"); onClicked: { n.setup = false; Ai.fresh(); n.land() } }
        T { visible: Ai.chats.length === 0; x: 14; width: 202; y: 66; text: L.t("Тут будуть твої розмови"); opacity: 0.45; wrapMode: Text.Wrap }
        ListView {
            x: 12; y: 56; width: 206; height: n.height - 116; clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
            model: Ai.chats.length
            delegate: Rectangle {
                id: row
                required property int index
                readonly property var it: Ai.chats[index]
                readonly property bool sel: it?.id === Ai.cur
                width: 206; height: 38; radius: 14
                color: sel ? Qt.alpha(n.cfg.color1, 0.28) : m.containsMouse || dm.containsMouse ? Theme.fade(0.1) : "transparent"
                Behavior on color { ColorAnimation { duration: 160 } }
                T { x: 14; width: 206 - 28 - (bin.visible ? 22 : 0); anchors.verticalCenter: parent.verticalCenter; text: row.it?.title || L.t("Нова розмова"); opacity: row.it?.title ? 1 : 0.5; font.bold: row.sel }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); n.setup = false; Ai.cur = row.it.id; n.land() } }
                Icon { id: bin; visible: m.containsMouse || dm.containsMouse; anchors.right: parent.right; anchors.rightMargin: 11; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "trash"; opacity: dm.containsMouse ? 1 : 0.5
                    MouseArea { id: dm; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; onClicked: { Sfx.pick(); Ai.drop(row.it.id) } } }
            }
        }
        // хто відповідає; клац відкриває вибір
        Rectangle {
            x: 12; y: n.height - 52; width: 206; height: 40; radius: 20; color: n.setup ? Qt.alpha(n.cfg.color1, 0.28) : wm.containsMouse ? Theme.fade(0.14) : Theme.fade(0.07)
            Behavior on color { ColorAnimation { duration: 160 } }
            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: "spark"; tint: n.cfg.color1 }
            T { x: 40; width: 154; anchors.verticalCenter: parent.verticalCenter; text: Ai.ready ? Ai.model : L.t("Не підключено") }
            MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); if (Ai.ready) n.setup = !n.setup } }
        }
    }

    AiSetup { id: keys; x: 242; visible: n.joining; cfg: n.cfg; canLeave: Ai.ready; onLeave: n.setup = false; onOpened: url => { n.s.open = false; n.s.save("_link", url) } }

    // ── чат ──
    Rectangle {
        visible: !n.joining
        x: 242; width: 638; height: n.height; radius: 24; color: Theme.fade(0.055)
        readonly property var msgs: Ai.chat?.msgs ?? []
        id: pane
        readonly property bool here: Ai.busy && Ai.busyIn === Ai.cur
        Flickable {
            id: flick
            x: 18; y: 12; width: 602; height: parent.height - 24 - box.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            contentHeight: talk.height + 12
            Item { id: foot; property bool stick: true; function snap() { stick = true; flick.contentY = Math.max(0, flick.contentHeight - flick.height) } }
            // нижній край тримаємо на виду, доки людина сама не прокрутила вгору
            onContentHeightChanged: if (foot.stick) contentY = Math.max(0, contentHeight - height)
            onHeightChanged: if (foot.stick) contentY = Math.max(0, contentHeight - height)
            onMovementEnded: foot.stick = contentY + height > contentHeight - 30
            WheelHandler { onWheel: e => { flick.contentY = Math.max(0, Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY - e.angleDelta.y * 0.7)); foot.stick = flick.contentY + flick.height > flick.contentHeight - 30 } }
            Column {
                id: talk
                width: 602; spacing: 10
                Repeater { model: pane.msgs.length; AiSay { required property int index; cfg: n.cfg; msg: pane.msgs[index] ?? ({}); last: index === pane.msgs.length - 1 && !pane.here; onAgain: { foot.snap(); Ai.again() } } }
                AiSay { visible: pane.here && Ai.live !== ""; cfg: n.cfg; msg: ({ role: "assistant", content: Ai.live }); live: true; edge: Ai.edge }
                // думає: хвиля з трьох крапель
                Row {
                    visible: pane.here && Ai.live === ""; spacing: 6; height: 30; x: 4
                    Repeater { model: 3; Rectangle {
                        id: dot
                        required property int index
                        y: 12; width: 8; height: 8; radius: 4; color: n.cfg.color1
                        SequentialAnimation on y { running: dot.visible; loops: Animation.Infinite
                            PauseAnimation { duration: dot.index * 130 } NumberAnimation { to: 5; duration: 260; easing.type: Easing.OutSine } NumberAnimation { to: 12; duration: 320; easing.type: Easing.InSine } PauseAnimation { duration: 520 - dot.index * 130 } }
                    } }
                }
            }
        }
        Column {
            visible: pane.msgs.length === 0 && !pane.here; anchors.horizontalCenter: parent.horizontalCenter; y: (flick.height - height) / 2 + 12; spacing: 10
            Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 38; height: 38; name: "spark"; tint: n.cfg.color1 }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Питай що завгодно"); font { pixelSize: 18; bold: true } }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Файлів і екрана він не бачить, лише те, що ти напишеш"); opacity: 0.55 }
        }
        Rectangle {
            id: box
            x: 12; width: parent.width - 24; height: Math.min(116, Math.max(44, edit.contentHeight + 24)); y: parent.height - height - 12; radius: 22
            color: Theme.fade(edit.activeFocus ? 0.12 : 0.08); border { width: edit.activeFocus ? 2 : 0; color: n.cfg.color1 }
            Flickable {
                id: ef
                x: 18; y: 12; width: parent.width - 74; height: parent.height - 24; clip: true; contentHeight: edit.contentHeight; boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    KeySound {}
                    id: edit
                    width: ef.width; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                    color: Theme.text; font.pixelSize: 15; selectionColor: n.cfg.color1; selectedTextColor: Theme.bg
                    // Enter надсилає, Shift + Enter починає новий рядок
                    Keys.onPressed: e => {
                        if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) { e.accepted = true; n.go() }
                    }
                    onCursorRectangleChanged: { const r = cursorRectangle; if (r.y < ef.contentY) ef.contentY = r.y; else if (r.y + r.height > ef.contentY + ef.height) ef.contentY = r.y + r.height - ef.height }
                    T { visible: edit.text === ""; text: L.t("Напиши щось…"); font.pixelSize: 15; opacity: 0.4 }
                }
            }
            MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.IBeamCursor; onClicked: edit.forceActiveFocus() }
            Rectangle {
                readonly property bool can: Ai.busy || edit.text.trim() !== ""
                anchors { right: parent.right; rightMargin: 6; bottom: parent.bottom; bottomMargin: 6 } width: 32; height: 32; radius: 16; color: can ? n.cfg.color1 : Theme.fade(0.1)
                scale: gm.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } } Behavior on color { ColorAnimation { duration: 160 } }
                Icon { visible: !Ai.busy; anchors.centerIn: parent; width: 17; height: 17; name: "send"; tint: parent.can ? Theme.bg : Theme.text }
                Rectangle { visible: Ai.busy; anchors.centerIn: parent; width: 11; height: 11; radius: 3; color: Theme.bg }
                MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); if (Ai.busy) Ai.stop(); else n.go() } }
            }
        }
    }
    function go() { if (Ai.send(edit.text)) { edit.text = ""; foot.snap() } }
}
