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
    property string held: ""         // що вже затиснуто, поки слухаємо
    signal leave()
    onWarnChanged: if (warn) hide.restart()
    Timer { id: hide; interval: 7000; onTriggered: b.warn = "" }
    // як клавіша підписана на клавіатурі
    readonly property var signs: ({ comma: ",", period: ".", minus: "−", equal: "=", slash: "/", semicolon: ";", apostrophe: "'", grave: "`", bracketleft: "[", bracketright: "]", backslash: "\\", left: "←", right: "→", up: "↑", down: "↓", Return: "Enter", Escape: "Esc", BackSpace: "Backspace", Prior: "Page Up", Next: "Page Down", SPACE: "Space", Print: "Print" })
    function pretty(keys) { return keys.split(" + ").map(k => signs[k] ?? k).join(" + ") }
    // приклади команд: лише те, що справді встановлено
    readonly property var ideas: {
        const all = DesktopEntries.applications.values, has = c => all.some(e => { const x = String(e.command?.[0] ?? "").split("/").pop(); return x === c })
        const term = ["kitty", "foot", "ghostty", "alacritty", "wezterm", "konsole", "gnome-terminal"].find(has)
        return (term ? [[L.t("Термінал"), term]] : []).concat([["Firefox", "firefox"], ["Chromium", "chromium"], ["Brave", "brave"], ["VS Code", "code"], ["Steam", "steam"], ["Discord", "discord"], ["Telegram", "Telegram"], ["Spotify", "spotify"], ["OBS", "obs"]].filter(x => has(x[1]))).slice(0, 5)
    }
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
        ["voice", "SUPER + SHIFT + A", L.t("Говорити з ШІ"), "voice toggle"],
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
        onLoaded: try {
            // записане, але таке саме, як типове, зміною не вважаємо
            const o = JSON.parse(text()); for (const x of b.builtin) if (o[x[0]] === x[1]) delete o[x[0]]
            b.over = o
        } catch (e) {}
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
    FileView { id: baseLua; path: Quickshell.shellPath("base.lua"); blockLoading: true; watchChanges: true; printErrors: false; onFileChanged: baseLua.reload(); onLoaded: b.full = /true/.test(text()); onSaved: reload.restart() }
    // стіл відкривається на тому моніторі, де людина зараз; ставить driftline.lua
    property bool here: false
    FileView { id: desksLua; path: Quickshell.shellPath("desks.lua"); blockLoading: true; printErrors: false; onSaved: reload.restart() }
    Process { id: desks; running: true; command: ["bash", Quickshell.shellPath("scripts/desks.sh"), Quickshell.shellPath("")]; stdout: StdioCollector { onStreamFinished: b.here = /here/.test(text) } }
    FileView { id: lua; path: Quickshell.shellPath("userbinds.lua"); printErrors: false; onSaved: reload.restart() }
    FileView { id: keyLua; path: Quickshell.shellPath("keys.lua"); printErrors: false; onSaved: reload.restart() }
    Timer { id: reload; interval: 200; onTriggered: { Wm.reload(); look.restart() } }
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
        command: Wm.ctl.concat(["binds", "-j"])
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
    function listen(what) { rec = what; warn = ""; held = ""; trap.forceActiveFocus() }
    function caught(keys) {
        const target = rec
        const busy = usedBy(keys, target === "new" ? "my:" + editing : target)
        const mine = target === "new" ? editing : target === "off" ? "" : keysOf(builtin.find(x => x[0] === target))
        rec = ""; trap.focus = false
        if (target === "off") { if (busy || works(keys)) remove(keys); else warn = pretty(keys) + L.t(" нічого не робить, прибирати нема чого"); return }
        if (busy) { warn = pretty(keys) + L.t(" уже зайнято: ") + busy; return }
        warn = works(keys) && keys !== mine ? pretty(keys) + L.t(" уже має дію в Hyprland, твоя її замінить").replace("Hyprland", Wm.title) : ""
        if (target === "new") { combo = keys; return }
        free(keys)
        const next = Object.assign({}, over)
        if (builtin.find(x => x[0] === target)[1] === keys) delete next[target]; else next[target] = keys
        applyKeys(next)
    }
    // прибрану клавішу знову зайняли: зі списку прибраних вона йде лише тепер, а не від самого натискання
    function free(keys) { if (off.indexOf(keys) >= 0) applyOff(off.filter(k => k !== keys)) }
    function edit(item) { editing = item.keys; combo = item.keys; cmd.text = item.cmd; warn = ""; contentY = 0 }
    function clear() { editing = ""; combo = ""; cmd.text = ""; warn = "" }
    function add() {
        const c = cmd.text.trim()
        if (!combo || !c) return
        free(combo)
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
            const mods = [[Qt.MetaModifier, "SUPER"], [Qt.ControlModifier, "CTRL"], [Qt.AltModifier, "ALT"], [Qt.ShiftModifier, "SHIFT"]].filter(m => e.modifiers & m[0]).map(m => m[1])
            const self = ({ [Qt.Key_Meta]: "SUPER", [Qt.Key_Super_L]: "SUPER", [Qt.Key_Super_R]: "SUPER", [Qt.Key_Control]: "CTRL", [Qt.Key_Alt]: "ALT", [Qt.Key_Shift]: "SHIFT" })[e.key]
            b.held = ["SUPER", "CTRL", "ALT", "SHIFT"].filter(m => mods.includes(m) || m === self).join(" + ")
            const k = b.keyName(e.nativeScanCode)
            // літера без Super, Ctrl чи Alt зламала б набір тексту
            if (!k || (!strong && !/^F\d|Print/.test(k))) return
            Sfx.key(false)
            b.caught(mods.concat(k).join(" + "))
        }
        Keys.onReleased: b.held = ""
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
                T { id: t; anchors.centerIn: parent; text: b.signs[parent.modelData] ?? parent.modelData; font { pixelSize: caps.size; bold: true } }
            }
        }
    }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        signal clicked()
        property bool dim: false
        width: Math.max(height, pt.implicitWidth + 22); height: 28; radius: 14; opacity: dim ? 0.4 : 1; enabled: !dim
        color: main || pm.containsMouse ? b.cfg.color1 : Theme.fade(0.1)
        Behavior on color { ColorAnimation { duration: 180 * Load.k } }
        scale: pm.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
        T { id: pt; anchors.centerIn: parent; text: pill.label; font.pixelSize: 12; color: pill.main || pm.containsMouse ? Theme.bg : Theme.text }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); pill.clicked() } }
    }

    component Switch: Rectangle {
        property bool on
        width: 46; height: 26; radius: 13; color: on ? b.cfg.color1 : Theme.fade(0.16)
        Behavior on color { ColorAnimation { duration: 220 * Load.k } }
        Rectangle { y: 3; x: parent.on ? 23 : 3; Behavior on x { NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } } width: 20; height: 20; radius: 10; color: parent.on ? Theme.bg : Theme.text }
    }
    // рядок у спільній картці: заокруглені лише краї
    component Line: Rectangle {
        property bool first: true
        property bool last: true
        property bool hot: false     // саме зараз слухаємо чи редагуємо
        property alias hovered: over.hovered
        width: col.width; height: 40; color: hot ? Theme.fade(0.16) : over.hovered ? Theme.fade(0.1) : Theme.fade(0.055)
        topLeftRadius: first ? 16 : 4; topRightRadius: topLeftRadius; bottomLeftRadius: last ? 16 : 4; bottomRightRadius: bottomLeftRadius
        border { width: hot ? 2 : 0; color: b.cfg.color1 }
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        HoverHandler { id: over }
    }
    component Lamp: Rectangle { property string keys; width: 8; height: 8; radius: 4; visible: b.ready && keys !== ""; color: b.works(keys) ? "#6ee7a8" : "#ff6b61" }
    component Head: T { topPadding: 8; leftPadding: 6; font { pixelSize: 12; bold: true } opacity: 0.55 }

    // попередження завжди перед очима, хоч де ти прогорнув
    Rectangle {
        z: 5; x: (b.width - width) / 2; y: b.contentY + b.height - 56 + (b.warn ? 0 : 24)
        width: Math.min(b.width - 40, wt.implicitWidth + 60); height: 40; radius: 20; color: Qt.tint(Theme.bg, "#40ff5a6a"); border { width: 1; color: "#ff5a6a" }
        opacity: b.warn ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
        Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "keys"; tint: "#ff5a6a" }
        T { id: wt; property string last; x: 42; width: parent.width - 58; anchors.verticalCenter: parent.verticalCenter; text: last; font.bold: true
            Connections { target: b; function onWarnChanged() { if (b.warn) wt.last = b.warn } } }
        MouseArea { anchors.fill: parent; onClicked: b.warn = "" }
    }

    Column {
        id: col
        width: b.width; spacing: 8

        // ── своє сполучення ──
        Rectangle {
            width: parent.width; height: 104; radius: 18; color: Theme.fade(0.055)
            Rectangle {
                x: 12; y: 12; width: 290; height: 40; radius: 13; color: Theme.fade(b.rec === "new" ? 0.14 : box.containsMouse ? 0.12 : 0.07)
                border { width: b.rec === "new" ? 2 : 0; color: b.cfg.color1 } Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                Caps { anchors.centerIn: parent; keys: b.rec === "new" ? b.held : b.combo }
                T { anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 20); visible: b.rec === "new" ? !b.held : !b.combo
                    text: b.rec === "new" ? L.t("Натисни комбінацію… (Esc скасує)") : L.t("Клацни тут і натисни клавіші") }
                MouseArea { id: box; anchors.fill: parent; hoverEnabled: true; onClicked: b.listen("new") }
            }
            Rectangle {
                x: 312; y: 12; width: parent.width - 324; height: 40; radius: 13; color: Theme.fade(cmd.activeFocus ? 0.12 : 0.07)
                border { width: cmd.activeFocus ? 2 : 0; color: b.cfg.color1 }
                TextInput {
                    font.family: Theme.face
                    KeySound {}
                    id: cmd
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true; color: Theme.text; font.pixelSize: 13
                    onAccepted: b.add()
                    Keys.onEscapePressed: focus = false
                    T { anchors.verticalCenter: parent.verticalCenter; visible: !cmd.text; opacity: 0.45; text: L.t("Команда, наприклад: firefox") }
                }
            }
            Row { x: 12; y: 64; spacing: 6; Repeater { model: b.ideas; Pill { required property var modelData; label: modelData[0]; onClicked: cmd.text = modelData[1] } } }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 12; y: 64; spacing: 6
                Pill { visible: b.editing !== "" || b.combo !== ""; label: L.t("Скасувати"); onClicked: b.clear() }
                Pill { main: true; label: b.editing ? L.t("Зберегти") : L.t("Додати"); dim: !b.combo || !cmd.text.trim(); onClicked: b.add() }
            }
        }

        Head { visible: b.items.length > 0; text: L.t("Мої клавіші") }
        Column {
            visible: b.items.length > 0; spacing: 2
            Repeater {
                model: b.items
                Line {
                    id: row
                    required property var modelData
                    required property int index
                    first: index === 0; last: index === b.items.length - 1; hot: b.editing === modelData.keys
                    transform: Appear { side: true; from: 40; delay: row.index * 45 }
                    Lamp { x: 14; anchors.verticalCenter: parent.verticalCenter; keys: row.modelData.keys }
                    T { x: 32; width: 226; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.cmd }
                    Caps { x: 270; anchors.verticalCenter: parent.verticalCenter; keys: row.modelData.keys; size: 11 }
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                        Pill { label: "▶"; onClicked: Quickshell.execDetached(["sh", "-c", 'sh -c "$1"; :', "sh", row.modelData.cmd]) }
                        Pill { label: L.t("Змінити"); onClicked: b.edit(row.modelData) }
                        Pill { label: "✕"; onClicked: { b.clear(); b.apply(b.items.filter((o, i) => i !== row.index)) } }
                    }
                }
            }
        }

        Head { text: L.t("Вбудовані") }
        Column {
            spacing: 2
            Repeater {
                model: b.builtin
                Line {
                    id: own
                    required property var modelData
                    required property int index
                    readonly property string keys: b.keysOf(modelData)
                    first: index === 0; last: index === b.builtin.length - 1; hot: b.rec === modelData[0]
                    Lamp { x: 14; anchors.verticalCenter: parent.verticalCenter; keys: own.keys }
                    T { x: 32; width: 226; anchors.verticalCenter: parent.verticalCenter; text: own.modelData[2] }
                    Caps { x: 270; anchors.verticalCenter: parent.verticalCenter; size: 11; keys: own.hot ? b.held : own.keys }
                    T { x: 270; anchors.verticalCenter: parent.verticalCenter; visible: !own.hot && own.keys === ""; opacity: 0.5; text: L.t("Прибрано") }
                    T { x: 270; width: 270; anchors.verticalCenter: parent.verticalCenter; visible: own.hot && !b.held; text: L.t("Натисни нову комбінацію… (Esc скасує)") }
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                        Pill {
                            visible: b.over[own.modelData[0]] !== undefined; label: L.t("Як було")
                            onClicked: {
                                const busy = b.usedBy(own.modelData[1], own.modelData[0])
                                if (busy) { b.warn = b.pretty(own.modelData[1]) + L.t(" уже зайнято: ") + busy; return }
                                const n = Object.assign({}, b.over); delete n[own.modelData[0]]; b.free(own.modelData[1]); b.applyKeys(n)
                            }
                        }
                        // спершу ховаємо налаштування: інакше те, що відкриється, опиниться за ними
                        Pill { label: "▶"; onClicked: { if (own.modelData[0] !== "guide") b.leave(); if (own.modelData[0] !== "settings") Quickshell.execDetached(["sh", "-c", 'sleep 0.4; exec "$@"', "sh", "qs", "-p", Quickshell.shellPath(""), "ipc", "call"].concat(own.modelData[3].split(" "))) } }
                        Pill { label: L.t("Змінити"); onClicked: b.listen(own.modelData[0]) }
                        Pill { dim: own.keys === ""; label: "✕"; onClicked: b.remove(own.keys) }
                    }
                }
            }
        }

        Head { text: L.t("Ще") }
        Column {
            spacing: 2
            Line {
                height: 54; last: false
                T { x: 20; y: 8; text: L.t("Клавіші для вікон від Driftline"); font { pixelSize: 14; bold: true } }
                T { x: 20; y: 29; width: 690; opacity: 0.6; font.pixelSize: 12; text: L.t("SUPER + Q термінал, C закрити, E файли, F браузер, стрілки й цифри. Замінять ті, що вже є") }
                Switch { x: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; on: b.full }
                MouseArea { anchors.fill: parent; onClicked: { Sfx.play(b.full ? "off" : "on"); b.full = !b.full; baseLua.setText("return " + b.full + "\n") } }
            }
            Line {
                visible: Wm.hypr && Screens.all.length > 1; height: 54; first: false; last: false
                T { x: 20; y: 8; text: L.t("Стіл відкривається на цьому моніторі"); font { pixelSize: 14; bold: true } }
                T { x: 20; y: 29; width: 690; opacity: 0.6; font.pixelSize: 12; text: L.t("SUPER + цифра не перекидає на інший монітор, де цей стіл був відкритий") }
                Switch { x: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; on: b.here }
                MouseArea { anchors.fill: parent; onClicked: { Sfx.play(b.here ? "off" : "on"); b.here = !b.here; desksLua.setText("return " + b.here + "\n") } }
            }
            Line {
                height: 54 + (b.off.length ? offs.height + 12 : 0); first: false; hot: b.rec === "off"
                T { x: 20; y: 8; text: L.t("Прибрати клавішу"); font { pixelSize: 14; bold: true } }
                T { x: 20; y: 29; width: 640; opacity: 0.6; font.pixelSize: 12; text: b.rec === "off" ? L.t("Натисни комбінацію… (Esc скасує)") : L.t("Будь-яку, навіть із твого конфігу Hyprland. Повернути можна тут же").replace("Hyprland", Wm.title) }
                Pill { anchors.right: parent.right; anchors.rightMargin: 12; y: 13; label: b.rec === "off" ? L.t("Слухаю…") : L.t("Вибрати"); onClicked: b.listen("off") }
                Flow {
                    id: offs
                    x: 20; y: 54; width: parent.width - 40; spacing: 6
                    Repeater { model: b.off; Pill { required property string modelData; label: b.pretty(modelData) + "  ↩"; onClicked: b.applyOff(b.off.filter(k => k !== modelData)) } }
                }
            }
        }
    }
}
