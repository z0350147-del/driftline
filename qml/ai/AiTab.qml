import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// вкладка «ШІ»: розмови зліва, чат справа; без ключа спершу підключення
Item {
    id: n
    property var cfg
    property var s
    property int corner: 0      // місце вгорі праворуч під хрестик бічного вікна
    signal gripRemoved()
    width: 880; height: 380
    property bool setup: false
    property var attached: []
    property var loadJobs: []
    property bool reading: false
    property bool sendAfterLoad: false
    property string uploadError: ""
    readonly property int traySpace: attached.length > 0 || reading || uploadError !== "" ? 52 : 0
    readonly property bool joining: setup || !Ai.ready
    readonly property bool choosing: pick.visible && !joining
    readonly property bool typing: edit.activeFocus || keys.typing
    // є щось недороблене: вікно не ховаємо саме
    readonly property bool draft: edit.text !== "" || attached.length > 0 || reading || keys.typing || warn.visible
    function land() { if (visible && !joining && !choosing) edit.forceActiveFocus() }
    onVisibleChanged: { warn.visible = false; if (visible) { setup = false; pick.visible = false; Qt.callLater(land); foot.snap() } }
    Connections { target: n.s; function onOpenChanged() { if (n.s.open) Qt.callLater(n.land) } }
    onJoiningChanged: Qt.callLater(land)

    function prepare(request) {
        uploadError = ""
        loadJobs = loadJobs.concat([request])
        readNext()
    }
    function readNext() {
        if (reading || !loadJobs.length) return
        reading = true
        prepareFile.query = JSON.stringify(loadJobs[0]); prepareFile.running = true
    }
    function loaded(text) {
        reading = false
        loadJobs = loadJobs.slice(1)
        let d = {}
        try { d = JSON.parse(text) } catch (e) { d = { error: L.t("Не вдалося підготувати файл") } }
        if (d.error) uploadError = ({
            missing: L.t("Цього файла більше немає"),
            secret: L.t("Файли з ключами або паролями не можна додавати до чату"),
            too_large: L.t("Файл більший за 25 МБ"),
            unsupported: L.t("Цей тип файла поки не підтримується"),
            bad_path: L.t("Цю адресу файла не можна додати"),
            clipboard_empty: L.t("Буфер обміну порожній"),
            too_many: L.t("За раз можна додати не більше 10 файлів"),
            read_failed: L.t("Не вдалося прочитати буфер або файл")
        })[d.error] ?? d.error
        if (Array.isArray(d.files)) attached = attached.concat(d.files).slice(0, 10)
        if (typeof d.text === "string") edit.insert(edit.cursorPosition, d.text)
        Qt.callLater(() => {
            if (loadJobs.length) readNext()
            else if (sendAfterLoad) n.go()
        })
    }
    function paste() { prepare({ mode: "paste" }) }
    function addFiles(urls) {
        const list = Array.from(urls).map(String)
        if (list.length) prepare({ mode: "files", files: list })
    }
    Process {
        id: prepareFile
        property string query
        command: ["python3", Quickshell.shellPath("scripts/aiattach.py")]
        stdinEnabled: true
        onStarted: { write(query + "\n"); query = "" }
        stdout: StdioCollector { onStreamFinished: n.loaded(text) }
        onExited: if (n.reading && !stdout.text) n.loaded("")
    }

    // ── розмови ──
    // клац повз кнопки не має закривати меню посеред розмови
    MouseArea { anchors.fill: parent; onClicked: if (!n.joining && !n.choosing) edit.forceActiveFocus() }
    Rectangle {
        width: 230; height: n.height; radius: 24; color: Theme.fade(0.055)
        Btn { x: 12; y: 12; width: 206; cfg: n.cfg; on: true; label: L.t("+  Нова розмова"); onClicked: { n.setup = false; pick.visible = false; Ai.fresh(); n.land() } }
        T { visible: Ai.chats.length === 0; x: 14; width: 202; y: 66; text: L.t("Тут будуть твої розмови"); opacity: 0.45; wrapMode: Text.Wrap }
        ListView {
            x: 12; y: 56; width: 206; height: n.height - (n.corner ? 204 : 160); clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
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
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); n.setup = false; pick.visible = false; Ai.cur = row.it.id; n.land() } }
                Icon { id: bin; visible: m.containsMouse || dm.containsMouse; anchors.right: parent.right; anchors.rightMargin: 11; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "trash"; opacity: dm.containsMouse ? 1 : 0.5
                    MouseArea { id: dm; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; onClicked: { Sfx.pick(); Ai.drop(row.it.id) } } }
            }
        }
        // лише в бічному вікні: прибрати зачіпку біля краю екрана
        Rectangle {
            readonly property bool off: !n.cfg.aiGrip
            visible: n.corner > 0
            x: 12; y: n.height - 140; width: 206; height: 38; radius: 19
            color: off ? Qt.alpha(n.cfg.color1, 0.28) : grm.containsMouse ? Theme.fade(0.14) : Theme.fade(0.07)
            Behavior on color { ColorAnimation { duration: 160 } }
            T { x: 14; width: 138; anchors.verticalCenter: parent.verticalCenter; text: L.t("Прибрати зачіпку"); font.pixelSize: 12 }
            Rectangle {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                width: 36; height: 20; radius: 10; color: parent.off ? n.cfg.color1 : Theme.fade(0.2)
                Behavior on color { ColorAnimation { duration: 180 } }
                Rectangle { y: 3; x: parent.parent.off ? 19 : 3; width: 14; height: 14; radius: 7; color: parent.parent.off ? Theme.bg : Theme.text; Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
            }
            MouseArea { id: grm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { const off = !parent.off; Sfx.play(off ? "off" : "on"); n.s.save("aiGrip", !off); if (off) n.gripRemoved() } }
        }
        // автопілот: вмикається лише після попередження; поки ШІ працює, не чіпається, щоб він сам його не перемкнув
        Rectangle {
            x: 12; y: n.height - 96; width: 206; height: 38; radius: 19; opacity: Ai.busy ? 0.5 : 1
            color: Ai.auto ? Qt.alpha(n.cfg.color1, 0.28) : am.containsMouse ? Theme.fade(0.14) : Theme.fade(0.07)
            Behavior on color { ColorAnimation { duration: 160 } }
            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: "bolt"; tint: n.cfg.color1 }
            T { x: 40; width: 112; anchors.verticalCenter: parent.verticalCenter; text: L.t("Автопілот"); font.bold: Ai.auto }
            Rectangle {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                width: 36; height: 20; radius: 10; color: Ai.auto ? n.cfg.color1 : Theme.fade(0.2)
                Rectangle { y: 3; x: Ai.auto ? 19 : 3; width: 14; height: 14; radius: 7; color: Ai.auto ? Theme.bg : Theme.text; Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
            }
            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { if (Ai.busy) return; Sfx.pick(); if (Ai.auto) Ai.auto = false; else warn.visible = true } }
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

    AiSetup { id: keys; x: 242; corner: n.corner; visible: n.joining; cfg: n.cfg; canLeave: Ai.ready; onLeave: n.setup = false; onOpened: url => { n.s.open = false; n.s.save("_link", url) } }

    AiFolder { id: pick; x: 242; corner: n.corner; visible: false; opacity: n.joining ? 0 : 1; enabled: !n.joining; cfg: n.cfg; onLeave: { visible = false; n.land() } onPicked: d => { Ai.give(d); visible = false; n.land() } }

    // ── чат ──
    Rectangle {
        visible: !n.joining && !pick.visible
        x: 242; width: 638; height: n.height; radius: 24; color: Theme.fade(0.055)
        readonly property var msgs: Ai.chat?.msgs ?? []
        id: pane
        readonly property bool here: Ai.busy && Ai.busyIn === Ai.cur
        DropArea {
            id: fileDrop
            anchors.fill: parent
            onEntered: drag => { if (!drag.hasUrls) drag.accepted = false }
            onDropped: drop => { n.addFiles(drop.urls); drop.accept(Qt.CopyAction) }
        }
        Rectangle {
            visible: fileDrop.containsDrag
            anchors { fill: parent; margins: 8 }
            z: 20; radius: 22; color: Qt.alpha(n.cfg.color1, 0.2)
            border { width: 2; color: Qt.alpha(n.cfg.color1, 0.9) }
            Column {
                anchors.centerIn: parent; spacing: 10
                Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 34; height: 34; name: "file"; tint: n.cfg.color1 }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Відпусти файли, щоб додати до повідомлення"); font { pixelSize: 16; bold: true } }
            }
        }
        Flickable {
            id: flick
            x: 18; y: n.corner ? 52 : 12; width: 602; height: parent.height - y - 12 - box.height - (free.visible ? 26 : 0); clip: true; boundsBehavior: Flickable.StopAtBounds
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
                Repeater { model: pane.msgs.length; AiSay { required property int index; cfg: n.cfg; msg: pane.msgs[index] ?? ({}); last: index === pane.msgs.length - 1 && !pane.here; onAgain: { foot.snap(); Ai.again() } onUndo: Ai.undo(index) } }
                AiSay { visible: pane.here && (Ai.live !== "" || Ai.did.length > 0); cfg: n.cfg; msg: ({ role: "assistant", content: Ai.live, did: Ai.did }); live: true; edge: Ai.edge }
                AiAsk { visible: pane.here && !!Ai.asking; cfg: n.cfg; it: Ai.asking; onAnswer: (ok, always) => Ai.reply(ok, always) }
                // думає: хвиля з трьох крапель
                Row {
                    visible: pane.here && !Ai.asking && (Ai.live === "" || Ai.step !== ""); spacing: 6; height: 30; x: 4
                    Repeater { model: 3; Rectangle {
                        id: dot
                        required property int index
                        y: 12; width: 8; height: 8; radius: 4; color: n.cfg.color1
                        SequentialAnimation on y { running: dot.visible; loops: Animation.Infinite
                            PauseAnimation { duration: dot.index * 130 } NumberAnimation { to: 5; duration: 260; easing.type: Easing.OutSine } NumberAnimation { to: 12; duration: 320; easing.type: Easing.InSine } PauseAnimation { duration: 520 - dot.index * 130 } }
                    } }
                    T { visible: Ai.step !== ""; y: 6; leftPadding: 6; width: Math.min(implicitWidth, 540); text: Ai.step; opacity: 0.6; elide: Text.ElideMiddle }
                }
            }
        }
        Column {
            visible: pane.msgs.length === 0 && !pane.here; anchors.horizontalCenter: parent.horizontalCenter; y: (flick.height - height) / 2 + 12; spacing: 10
            Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 38; height: 38; name: "spark"; tint: n.cfg.color1 }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Питай що завгодно"); font { pixelSize: 18; bold: true } }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Він може глянути на екран, виконати команду чи змінити файл, але спершу спитає"); width: Math.min(implicitWidth, 560); elide: Text.ElideMiddle; opacity: 0.55 }
        }
        // що дозволено без запитань; клац скасовує
        Row {
            id: free
            visible: Ai.free.length > 0; x: 22; y: box.y - 24; spacing: 8
            T { width: Math.min(implicitWidth, 430); text: L.t("Без запитань: ") + Ai.free.join(", "); font.pixelSize: 12; opacity: 0.6 }
            T { text: L.t("Питати знову"); font { pixelSize: 12; bold: true } color: n.cfg.color1; opacity: Ai.busy ? 0.4 : 1
                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: { if (Ai.busy) return; Sfx.pick(); Ai.askAgain() } } }
        }
        Rectangle {
            id: box
            x: 12; width: parent.width - 24; height: Math.min(168, Math.max(44, edit.contentHeight + 24) + n.traySpace); y: parent.height - height - 12; radius: 22
            color: Theme.fade(edit.activeFocus ? 0.12 : 0.08); border { width: edit.activeFocus ? 2 : 0; color: n.cfg.color1 }
            Item {
                visible: n.traySpace > 0
                x: 10; y: 7; width: parent.width - 20; height: 42
                ListView {
                    anchors.fill: parent; orientation: ListView.Horizontal; spacing: 6; clip: true; boundsBehavior: Flickable.StopAtBounds
                    model: n.attached.length + (n.reading ? 1 : 0)
                    delegate: Rectangle {
                        required property int index
                        readonly property var file: index < n.attached.length ? n.attached[index] : null
                        width: file ? 148 : 166; height: 40; radius: 15
                        color: file ? Theme.fade(0.09) : Qt.alpha(n.cfg.color1, 0.14)
                        Image {
                            visible: file?.kind === "image"; x: 5; y: 4; width: 32; height: 32
                            source: visible ? "file://" + file.path : ""; fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Icon {
                            visible: !file || file.kind !== "image"; x: 10; anchors.verticalCenter: parent.verticalCenter
                            width: 18; height: 18; name: file ? "file" : "down"; tint: n.cfg.color1
                        }
                        T {
                            x: file?.kind === "image" ? 44 : 36; width: file ? parent.width - 64 : parent.width - 46
                            anchors.verticalCenter: parent.verticalCenter; text: file?.name ?? L.t("Читаю файли…")
                            elide: Text.ElideMiddle; font.pixelSize: 12
                        }
                        Rectangle {
                            visible: !file; x: parent.width - 25; anchors.verticalCenter: parent.verticalCenter
                            width: 10; height: 10; radius: 5; color: "transparent"
                            border { width: 2; color: n.cfg.color1 }
                            RotationAnimation on rotation { from: 0; to: 360; duration: 700; loops: Animation.Infinite; running: !file }
                            Rectangle { width: 3; height: 3; radius: 1.5; x: 0.5; y: -1; color: n.cfg.color1 }
                        }
                        MouseArea {
                            visible: !!file; anchors { top: parent.top; right: parent.right; bottom: parent.bottom } width: 24
                            onClicked: n.attached = n.attached.filter((x, i) => i !== index)
                            T { anchors.centerIn: parent; text: "×"; opacity: 0.65 }
                        }
                    }
                }
                T {
                    visible: n.uploadError !== ""; anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 18; text: n.uploadError; color: "#ff8c86"; elide: Text.ElideRight; font.pixelSize: 11
                }
            }
            Flickable {
                id: ef
                x: chip.width + 16; y: 12 + n.traySpace; width: parent.width - chip.width - 72; height: parent.height - 24 - n.traySpace; clip: true; contentHeight: edit.contentHeight; boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    KeySound {}
                    id: edit
                    width: ef.width; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                    color: Theme.text; font.pixelSize: 15; selectionColor: n.cfg.color1; selectedTextColor: Theme.bg
                    // Enter надсилає, Shift + Enter починає новий рядок
                    Keys.onPressed: e => {
                        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_V) { e.accepted = true; n.paste(); return }
                        if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) { e.accepted = true; n.go() }
                    }
                    onCursorRectangleChanged: { const r = cursorRectangle; if (r.y < ef.contentY) ef.contentY = r.y; else if (r.y + r.height > ef.contentY + ef.height) ef.contentY = r.y + r.height - ef.height }
                    T { visible: edit.text === ""; text: L.t("Напиши щось…"); font.pixelSize: 15; opacity: 0.4 }
                }
            }
            MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.IBeamCursor; onClicked: edit.forceActiveFocus() }
            // тека, яку бачить ШІ
            Rectangle {
                id: chip
                anchors { left: parent.left; leftMargin: 6; bottom: parent.bottom; bottomMargin: 6 }
                width: Ai.dir ? Math.min(170, Math.ceil(fm2.advanceWidth) + 64) : 32; height: 32; radius: 16; opacity: Ai.busy ? 0.6 : 1
                color: Ai.dir ? Qt.alpha(n.cfg.color1, 0.28) : fm.containsMouse ? Theme.fade(0.16) : Theme.fade(0.08); Behavior on color { ColorAnimation { duration: 160 } }
                Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "folder"; tint: Ai.dir ? n.cfg.color1 : Theme.text }
                TextMetrics { id: fm2; text: Ai.dir.replace(/.*\//, ""); font.pixelSize: 13 }
                T { visible: Ai.dir !== ""; x: 30; width: chip.width - 60; anchors.verticalCenter: parent.verticalCenter; text: fm2.text }
                MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (Ai.busy) return; Sfx.pick(); edit.focus = false; pick.show(Ai.dir) } }
                T { visible: Ai.dir !== ""; anchors { right: parent.right; rightMargin: 11; verticalCenter: parent.verticalCenter } text: "✕"; font.pixelSize: 11; opacity: xm.containsMouse ? 1 : 0.55
                    MouseArea { id: xm; anchors.fill: parent; anchors.margins: -9; hoverEnabled: true; onClicked: { Sfx.pick(); Ai.give("") } } }
            }
            Rectangle {
                readonly property bool hasDraft: edit.text.trim() !== "" || n.attached.length > 0 || n.reading
                readonly property bool can: Ai.busy || hasDraft
                anchors { right: parent.right; rightMargin: 6; bottom: parent.bottom; bottomMargin: 6 } width: 32; height: 32; radius: 16; color: can ? n.cfg.color1 : Theme.fade(0.1)
                scale: gm.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } } Behavior on color { ColorAnimation { duration: 160 } }
                Icon { visible: !Ai.busy || parent.hasDraft; anchors.centerIn: parent; width: 17; height: 17; name: "send"; tint: parent.can ? Theme.bg : Theme.text }
                Rectangle { visible: Ai.busy && !parent.hasDraft; anchors.centerIn: parent; width: 11; height: 11; radius: 3; color: Theme.bg }
                MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); if (Ai.busy && !parent.hasDraft) Ai.stop(); else n.go() } }
            }
        }
    }
    // ── попередження перед автопілотом ──
    Rectangle {
        id: warn
        visible: false; z: 40; anchors.fill: parent; radius: 24; color: Qt.alpha(Theme.bg, 0.86)
        onVisibleChanged: if (visible) edit.focus = false
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: e => e.accepted = true }
        Rectangle {
            anchors.centerIn: parent; width: 560; height: words.height + 40; radius: 26; color: Qt.tint(Theme.bg, Theme.fade(0.08)); border { width: 2; color: "#ffb454" }
            Column {
                id: words
                x: 24; y: 20; width: parent.width - 48; spacing: 10
                Row {
                    spacing: 10
                    Icon { width: 22; height: 22; name: "bolt"; tint: "#ffb454" }
                    T { text: L.t("Увага: увімкнути Автопілот?"); font { pixelSize: 17; bold: true } }
                }
                Repeater {
                    model: [L.t("ШІ без запитань дивитиметься на екран, клацатиме мишею, друкуватиме, а ще створюватиме файли й мінятиме чи видалятиме ті, що створив сам."),
                        L.t("Він може помилитись або послухати чужий текст із сайту чи файлу: щось надіслати, купити чи змінити в налаштуваннях."),
                        L.t("Сам він відкриває лише відомі програми й сайти. Команди, завантаження, чужі файли й критичні дії потребують дозволу, а ризик клацання він оцінює сам. Зупинити його можна кнопкою «Зупинити ШІ».")]
                    T { required property string modelData; width: words.width; text: modelData; wrapMode: Text.Wrap; elide: Text.ElideNone; opacity: 0.85 }
                }
                Row {
                    anchors.right: parent.right; spacing: 8
                    Btn { cfg: n.cfg; label: L.t("Скасувати"); onClicked: warn.visible = false }
                    Btn { cfg: n.cfg; on: true; icon: "check"; label: L.t("Увімкнути"); onClicked: { Ai.auto = true; warn.visible = false; n.land() } }
                }
            }
        }
    }
    function go() {
        if (reading || loadJobs.length) { sendAfterLoad = true; return false }
        if (!Ai.send(edit.text, attached)) return false
        edit.text = ""; attached = []; uploadError = ""; sendAfterLoad = false; foot.snap(); return true
    }
}
