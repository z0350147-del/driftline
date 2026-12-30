import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

Flickable {
    id: b
    property var cfg
    property var items: []
    property var over: ({})          // змінені вбудовані: id -> клавіші
    property string combo: ""
    property string rec: ""          // "" не слухаємо, "new" форма, інакше id вбудованого
    property string editing: ""      // клавіші мого бінда, який редагуємо
    property string warn: ""
    contentHeight: col.height + 24; clip: true
    boundsBehavior: Flickable.StopAtBounds

    // id, клавіші, назва, команда ipc; той самий список у driftline.lua
    readonly property var builtin: [
        ["launcher", "SUPER + D", L.t("Пошук програм"), "launcher toggle"],
        ["settings", "SUPER + comma", L.t("Налаштування"), "settings toggle"],
        ["clipboard", "SUPER + SHIFT + V", L.t("Історія копіювання"), "clipboard toggle"],
        ["widgets", "SUPER + SHIFT + E", L.t("Редактор віджетів"), "widgets edit"],
        ["wallpapers", "SUPER + W", L.t("Шпалери"), "wallpapers toggle"],
        ["music", "SUPER + SHIFT + M", L.t("Музика"), "music toggle"],
        ["tray", "SUPER + T", L.t("Програми у фоні"), "tray toggle"],
        ["notes", "SUPER + SHIFT + N", L.t("Сповіщення"), "menu open 3"],
        ["shot", "Print", L.t("Знімок або відео екрана"), "tools shot"],
        ["shotFull", "SUPER + Print", L.t("Знімок екрана"), "tools shotFull"],
        ["ocr", "SUPER + SHIFT + T", L.t("Текст із картинки"), "tools ocr"],
        ["color", "SUPER + SHIFT + C", L.t("Колір з екрана"), "tools color"],
        ["emoji", "SUPER + period", L.t("Емодзі"), "launcher emoji"],
        ["record", "SUPER + SHIFT + R", L.t("Запис екрана"), "tools record"],
        ["lock", "SUPER + SHIFT + L", L.t("Екран блокування"), "lock lock"],
        ["power", "SUPER + Escape", L.t("Вимкнення і сон"), "power toggle"],
        ["guide", "SUPER + F1", L.t("Як користуватись"), "settings page 16"]
    ]
    function keysOf(x) { return over[x[0]] ?? x[1] }

    FileView {
        id: store; path: Quickshell.shellPath("binds.json"); blockLoading: true; printErrors: false
        onLoaded: try { b.items = JSON.parse(text()) } catch (e) {}
    }
    FileView {
        id: keyStore; path: Quickshell.shellPath("keys.json"); blockLoading: true; printErrors: false
        onLoaded: try { b.over = JSON.parse(text()) } catch (e) {}
    }
    // прибрані клавіші: Hyprland їх забуває, хоч би хто їх поставив
    property var off: []
    FileView { id: offStore; path: Quickshell.shellPath("off.json"); blockLoading: true; printErrors: false; onLoaded: try { b.off = JSON.parse(text()) } catch (e) {} }
    FileView { id: offLua; path: Quickshell.shellPath("off.lua"); printErrors: false; onSaved: reload.restart() }
    function applyOff(next) {
        off = next; offStore.setText(JSON.stringify(next))
        offLua.setText("-- пише Driftline, не редагуй\nreturn {\n" + next.map(k => "    " + JSON.stringify(k) + ",\n").join("") + "}\n")
    }
    function remove(keys) {
        const x = builtin.find(x => keysOf(x) === keys)
        if (x) { const n = Object.assign({}, over); n[x[0]] = ""; applyKeys(n) }
        else if (items.some(i => i.keys === keys)) apply(items.filter(i => i.keys !== keys))
        else if (off.indexOf(keys) < 0) applyOff(off.concat(keys))
    }
    // повний набір клавіш для вікон і програм; ставить driftline.lua
    property bool full: false
    FileView { id: baseLua; path: Quickshell.shellPath("base.lua"); blockLoading: true; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: b.full = /true/.test(text()); onSaved: reload.restart() }
    // стіл відкривається на тому моніторі, де людина зараз; ставить driftline.lua
    property bool here: false
    FileView { id: desksLua; path: Quickshell.shellPath("desks.lua"); blockLoading: true; printErrors: false; onSaved: reload.restart() }
    Process { id: desks; running: true; command: ["bash", Quickshell.shellPath("scripts/desks.sh"), Quickshell.shellPath("")]; stdout: StdioCollector { onStreamFinished: b.here = /here/.test(text) } }
    FileView { id: lua; path: Quickshell.shellPath("userbinds.lua"); printErrors: false; onSaved: reload.restart() }
    FileView { id: keyLua; path: Quickshell.shellPath("keys.lua"); printErrors: false; onSaved: reload.restart() }
    Timer { id: reload; interval: 200; onTriggered: { Quickshell.execDetached(["hyprctl", "reload"]); look.restart() } }
    // що насправді знає Hyprland: звідси позначки «працює»
    property var known: ({})
    property bool ready: false
    function sign(keys) {
        const p = keys.split(" + "), m = { SHIFT: 1, CTRL: 4, ALT: 8, SUPER: 64 }
        return p.slice(0, -1).reduce((n, x) => n + (m[x] ?? 0), 0) + "|" + p[p.length - 1].toLowerCase()
    }
    function works(keys) { return known[sign(keys)] === true }
    onVisibleChanged: if (visible) look.restart()
    Component.onCompleted: look.restart()
    Timer { id: look; interval: 700; onTriggered: asker.running = true }
    Process {
        id: asker
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: try { const k = {}; for (const x of JSON.parse(text)) k[x.modmask + "|" + x.key.toLowerCase()] = true; b.known = k; b.ready = true } catch (e) {} }
    }
    // поки слухаємо, Hyprland не перехоплює вже зайняті комбінації
    ShortcutInhibitor { window: b.QsWindow.window; enabled: b.rec !== "" }

    function apply(next) {
        items = next
        store.setText(JSON.stringify(next))
        lua.setText("-- пише Driftline, не редагуй\n" + next.map(i => "pcall(hl.unbind, " + JSON.stringify(i.keys) + ")\nhl.bind(" + JSON.stringify(i.keys) + ", hl.dsp.exec_cmd(" + JSON.stringify(i.cmd) + "))\n").join(""))
    }
    function applyKeys(next) {
        over = next
        keyStore.setText(JSON.stringify(next))
        keyLua.setText("-- пише Driftline, не редагуй\nreturn {\n" + Object.keys(next).map(k => "    " + k + " = " + JSON.stringify(next[k]) + ",\n").join("") + "}\n")
    }
    function usedBy(keys, self) {
        for (const x of builtin) if (x[0] !== self && keysOf(x) === keys) return x[2]
        for (const i of items) if (i.keys === keys && "my:" + i.keys !== self) return i.cmd
        return ""
    }
    function listen(what) { rec = what; warn = ""; trap.forceActiveFocus() }
    function caught(keys) {
        const target = rec
        const busy = usedBy(keys, target === "new" ? "my:" + editing : target)
        rec = ""; trap.focus = false
        if (target === "off") { if (busy || works(keys)) remove(keys); else warn = keys + L.t(" нічого не робить, прибирати нема чого"); return }
        if (busy) { warn = keys + L.t(" уже зайнято: ") + busy; return }
        if (off.indexOf(keys) >= 0) applyOff(off.filter(k => k !== keys))
        warn = works(keys) ? keys + L.t(" уже має дію в Hyprland, твоя її замінить") : ""
        if (target === "new") { combo = keys; return }
        const next = Object.assign({}, over)
        if (builtin.find(x => x[0] === target)[1] === keys) delete next[target]; else next[target] = keys
        applyKeys(next)
    }
    function edit(item) { editing = item.keys; combo = item.keys; cmd.text = item.cmd; warn = ""; contentY = 0 }
    function clear() { editing = ""; combo = ""; cmd.text = ""; warn = "" }
    function add() {
        const c = cmd.text.trim()
        if (!combo || !c) return
        apply(items.filter(i => i.keys !== combo && i.keys !== editing).concat({ keys: combo, cmd: c }))
        clear()
    }
    // фізичні клавіші, тому розкладка не заважає
    function keyName(code) {
        const rows = [[10, "1234567890"], [24, "QWERTYUIOP"], [38, "ASDFGHJKL"], [52, "ZXCVBNM"]]
        for (const r of rows) if (code >= r[0] && code < r[0] + r[1].length) return r[1][code - r[0]]
        if (code >= 67 && code <= 76) return "F" + (code - 66)
        return ({ 9: "Escape", 20: "minus", 21: "equal", 59: "comma", 60: "period", 95: "F11", 96: "F12", 65: "SPACE", 36: "Return", 23: "Tab", 107: "Print", 111: "up", 113: "left", 114: "right", 116: "down", 22: "BackSpace", 119: "Delete", 110: "Home", 115: "End", 112: "Prior", 117: "Next", 118: "Insert", 34: "bracketleft", 35: "bracketright", 47: "semicolon", 48: "apostrophe", 49: "grave", 51: "backslash", 61: "slash" })[code] ?? ""
    }

    Item {
        id: trap
        onActiveFocusChanged: if (!activeFocus) b.rec = ""
        Keys.onPressed: e => {
            if (!b.rec) return
            e.accepted = true
            const strong = e.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)
            if (e.key === Qt.Key_Escape && !e.modifiers) { b.rec = ""; focus = false; return }
            const k = b.keyName(e.nativeScanCode)
            // літера без Super, Ctrl чи Alt зламала б набір тексту
            if (!k || (!strong && !/^F\d|Print/.test(k))) return
            const mods = [[Qt.MetaModifier, "SUPER"], [Qt.ControlModifier, "CTRL"], [Qt.AltModifier, "ALT"], [Qt.ShiftModifier, "SHIFT"]].filter(m => e.modifiers & m[0]).map(m => m[1])
            Sfx.key(false)
            b.caught(mods.concat(k).join(" + "))
        }
    }

    component Caps: Row {
        id: caps
        property string keys
        property int size: 12
        spacing: 4
        Repeater {
            model: caps.keys ? caps.keys.split(" + ") : []
            Rectangle {
                required property string modelData
                width: Math.max(height, t.implicitWidth + caps.size + 4); height: caps.size * 2.2; radius: caps.size * 0.6
                color: Theme.fade(0.12); border { width: 1; color: Theme.fade(0.18) }
                T { id: t; anchors.centerIn: parent; text: parent.modelData; font { pixelSize: caps.size; bold: true } }
            }
        }
    }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        signal clicked()
        width: pt.implicitWidth + 28; height: 34; radius: 17
        color: main || pm.containsMouse ? b.cfg.color1 : Theme.fade(0.1)
        Behavior on color { ColorAnimation { duration: 180 } }
        scale: pm.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 3 } }
        T { id: pt; anchors.centerIn: parent; text: pill.label; color: pill.main || pm.containsMouse ? Theme.bg : Theme.text }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); pill.clicked() } }
    }

    Column {
        id: col
        width: b.width; spacing: 10

        // ── конструктор із прев'ю ──
        Rectangle {
            width: parent.width; height: 200; radius: 18; color: Theme.fade(0.05)
            Rectangle {
                x: 12; y: 12; width: parent.width - 24; height: 84; radius: 14
                color: Theme.fade(b.rec === "new" ? 0.14 : 0.06)
                border { width: b.rec === "new" ? 2 : 0; color: b.cfg.color1 }
                Caps { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; size: 17; keys: b.rec === "new" ? "" : b.combo }
                T { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; visible: b.rec === "new" || !b.combo; font.pixelSize: 15
                    text: b.rec === "new" ? L.t("Натисни комбінацію… (Esc скасує)") : L.t("Клацни тут і натисни клавіші") }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: 62; opacity: 0.6; width: Math.min(implicitWidth, parent.width - 20)
                    text: b.combo && cmd.text ? L.t("Натиснеш — запуститься ") + cmd.text : L.t("Клавіші + команда = своє сполучення") }
                MouseArea { anchors.fill: parent; onClicked: b.listen("new") }
            }
            Rectangle {
                x: 12; y: 104; width: parent.width - 24; height: 40; radius: 12; color: Theme.fade(cmd.activeFocus ? 0.12 : 0.06)
                TextInput {
                    KeySound {}
                    id: cmd
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text; font.pixelSize: 13
                    onAccepted: b.add()
                    T { anchors.verticalCenter: parent.verticalCenter; visible: !cmd.text; opacity: 0.45; text: L.t("Команда, наприклад: firefox") }
                }
            }
            Row {
                x: 12; y: 154; spacing: 8
                Repeater {
                    model: [[L.t("Термінал"), "kitty"], ["Firefox", "firefox"], ["VS Code", "code"], ["Steam", "steam"]]
                    Pill { required property var modelData; label: modelData[0]; onClicked: cmd.text = modelData[1] }
                }
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 12; y: 154; spacing: 8
                Pill { visible: b.editing !== ""; label: L.t("Скасувати"); onClicked: b.clear() }
                Pill { main: true; label: b.editing ? L.t("Зберегти") : L.t("Додати"); opacity: b.combo && cmd.text ? 1 : 0.4; onClicked: b.add() }
            }
        }
        T { visible: b.warn !== ""; text: b.warn; color: "#ff8b96"; font.bold: true }

        T { topPadding: 6; text: L.t("Мої клавіші"); font { pixelSize: 15; bold: true } }
        T { visible: !b.items.length; opacity: 0.5; text: L.t("Поки порожньо") }
        Repeater {
            model: b.items
            Rectangle {
                id: row
                required property var modelData
                required property int index
                width: col.width; height: 48; radius: 14; color: Theme.fade(b.editing === modelData.keys ? 0.14 : 0.05)
                transform: Appear { side: true; from: 40; delay: row.index * 45 }
                Caps { x: 10; anchors.verticalCenter: parent.verticalCenter; keys: row.modelData.keys }
                T { x: 280; width: 250; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.cmd }
                Rectangle { x: 545; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 4.5; visible: b.ready; color: b.works(row.modelData.keys) ? "#6ee7a8" : "#ff6b61" }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Pill { label: "▶"; onClicked: Quickshell.execDetached(["sh", "-c", 'sh -c "$1"; :', "sh", row.modelData.cmd]) }
                    Pill { label: L.t("Змінити"); onClicked: b.edit(row.modelData) }
                    Pill { label: "✕"; onClicked: { b.clear(); b.apply(b.items.filter((o, i) => i !== row.index)) } }
                }
            }
        }

        Rectangle {
            width: col.width; height: 66; radius: 18; color: Theme.fade(fm.containsMouse ? 0.1 : 0.055)
            T { x: 18; y: 13; text: L.t("Клавіші для вікон від Driftline"); font { pixelSize: 15; bold: true } }
            T { x: 18; y: 37; width: 690; opacity: 0.6; font.pixelSize: 12; text: L.t("SUPER + Q термінал, C закрити, E файли, F браузер, стрілки й цифри. Замінять ті, що вже є") }
            Rectangle {
                x: parent.width - 72; y: 17; width: 54; height: 32; radius: 16; color: b.full ? b.cfg.color1 : Theme.fade(0.16)
                Behavior on color { ColorAnimation { duration: 220 } }
                Rectangle { y: 4; x: b.full ? 26 : 4; Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } width: 24; height: 24; radius: 12; color: b.full ? Theme.bg : Theme.text }
            }
            MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.play(b.full ? "off" : "on"); b.full = !b.full; baseLua.setText("return " + b.full + "\n") } }
        }

        Rectangle {
            visible: Screens.all.length > 1
            width: col.width; height: 66; radius: 18; color: Theme.fade(hm.containsMouse ? 0.1 : 0.055)
            T { x: 18; y: 13; text: L.t("Стіл відкривається на цьому моніторі"); font { pixelSize: 15; bold: true } }
            T { x: 18; y: 37; width: 690; opacity: 0.6; font.pixelSize: 12; text: L.t("SUPER + цифра не перекидає на інший монітор, де цей стіл був відкритий") }
            Rectangle {
                x: parent.width - 72; y: 17; width: 54; height: 32; radius: 16; color: b.here ? b.cfg.color1 : Theme.fade(0.16)
                Behavior on color { ColorAnimation { duration: 220 } }
                Rectangle { y: 4; x: b.here ? 26 : 4; Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } width: 24; height: 24; radius: 12; color: b.here ? Theme.bg : Theme.text }
            }
            MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.play(b.here ? "off" : "on"); b.here = !b.here; desksLua.setText("return " + b.here + "\n") } }
        }

        Rectangle {
            width: col.width; height: 66 + (b.off.length ? offs.height + 14 : 0); radius: 18; color: Theme.fade(b.rec === "off" ? 0.14 : 0.055)
            border { width: b.rec === "off" ? 2 : 0; color: b.cfg.color1 }
            T { x: 18; y: 13; text: L.t("Прибрати клавішу"); font { pixelSize: 15; bold: true } }
            T { x: 18; y: 37; width: 560; opacity: 0.6; font.pixelSize: 12; text: b.rec === "off" ? L.t("Натисни комбінацію… (Esc скасує)") : L.t("Будь-яку, навіть із твого конфігу Hyprland. Повернути можна тут же") }
            Pill { anchors.right: parent.right; anchors.rightMargin: 14; y: 16; label: b.rec === "off" ? L.t("Слухаю…") : L.t("Вибрати"); onClicked: b.listen("off") }
            Flow {
                id: offs
                x: 18; y: 66; width: parent.width - 36; spacing: 8
                Repeater { model: b.off; Pill { required property string modelData; label: modelData + "  ↩"; onClicked: b.applyOff(b.off.filter(k => k !== modelData)) } }
            }
        }

        T { topPadding: 6; text: L.t("Вбудовані"); font { pixelSize: 15; bold: true } }
        T { opacity: 0.55; font.pixelSize: 12; text: L.t("Зелена крапка: Hyprland бачить клавішу. ▶ запускає дію без клавіатури.") }
        Repeater {
            model: b.builtin
            Rectangle {
                id: own
                required property var modelData
                readonly property bool live: b.rec === modelData[0]
                width: col.width; height: 48; radius: 14; color: Theme.fade(live ? 0.14 : 0.05)
                border { width: live ? 2 : 0; color: b.cfg.color1 }
                Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 4.5; visible: b.ready && b.keysOf(own.modelData) !== ""; color: b.works(b.keysOf(own.modelData)) ? "#6ee7a8" : "#ff6b61" }
                T { x: 32; anchors.verticalCenter: parent.verticalCenter; text: own.modelData[2]; font.pixelSize: 14 }
                Caps { x: 200; anchors.verticalCenter: parent.verticalCenter; visible: !own.live; keys: b.over[own.modelData[0]] ?? own.modelData[1] }
                T { x: 200; anchors.verticalCenter: parent.verticalCenter; visible: !own.live && b.keysOf(own.modelData) === ""; opacity: 0.5; text: L.t("Прибрано") }
                T { x: 200; anchors.verticalCenter: parent.verticalCenter; visible: own.live; text: L.t("Натисни нову комбінацію… (Esc скасує)") }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Pill {
                        visible: b.over[own.modelData[0]] !== undefined; label: L.t("Як було")
                        onClicked: {
                            const busy = b.usedBy(own.modelData[1], own.modelData[0])
                            if (busy) { b.warn = own.modelData[1] + L.t(" уже зайнято: ") + busy; b.contentY = 0; return }
                            const n = Object.assign({}, b.over); delete n[own.modelData[0]]; b.applyKeys(n)
                        }
                    }
                    Pill { label: "▶"; onClicked: Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call"].concat(own.modelData[3].split(" "))) }
                    Pill { label: L.t("Змінити"); onClicked: b.listen(own.modelData[0]) }
                    Pill { visible: b.keysOf(own.modelData) !== ""; label: "✕"; onClicked: b.remove(b.keysOf(own.modelData)) }
                }
            }
        }
    }
}
