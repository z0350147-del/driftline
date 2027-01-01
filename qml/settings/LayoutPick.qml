import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// розкладки клавіатури: які є, додати нову, чим перемикати. Пише kb.lua, читає його driftline.lua
Item {
    id: p
    property var cfg
    property var list: []           // { l: "ua", v: "" }
    property string opts: ""        // решта kb_options, їх не чіпаємо
    property string flip: ""        // grp:…
    property bool own: false        // розкладки задано тут, а не в конфігу Hyprland
    property bool full: false
    readonly property var found: {
        const q = field.text.trim().toLowerCase(); if (q.length < 2) return []
        return all.filter(x => !list.some(y => y.l === x.l && y.v === x.v) && (x.name + " " + (home[x.l] ?? "") + " " + (x.v ? "" : x.l)).toLowerCase().includes(q))
            .sort((x, y) => (x.v ? 1 : 0) - (y.v ? 1 : 0)).slice(0, 6)
    }
    readonly property bool odd: list.length > 0 && blind.indexOf(list[0].l) >= 0 && !/latin/.test(list[0].v)
    readonly property int tall: 62 + list.length * 46 + (odd ? 28 : 0) + 50 + found.length * 46 + (list.length > 1 || own ? 90 : 12)
    width: 776; height: tall

    // як мова зветься сама в себе: щоб знаходилось і так
    readonly property var home: ({ us: "English Англійська", gb: "English Англійська", ua: "Українська", pl: "Polski Польська", de: "Deutsch Німецька", es: "Español Іспанська", fr: "Français Французька", it: "Italiano Італійська", pt: "Português Португальська", br: "Português Португальська",
        cz: "Čeština Чеська", sk: "Slovenčina Словацька", ro: "Română Румунська", md: "Română Молдовська", hu: "Magyar Угорська", bg: "Български Болгарська", by: "Беларуская Білоруська", lt: "Lietuvių Литовська", lv: "Latviešu Латиська", ee: "Eesti Естонська", fi: "Suomi Фінська", se: "Svenska Шведська",
        no: "Norsk Норвезька", dk: "Dansk Данська", nl: "Nederlands Нідерландська", tr: "Türkçe Турецька", gr: "Ελληνικά Грецька", ge: "ქართული Грузинська", am: "Հայերեն Вірменська", il: "עברית Іврит", ara: "العربية Арабська", kz: "Қазақша Казахська", ru: "Русский Російська", rs: "Српски Сербська", hr: "Hrvatski Хорватська", si: "Slovenščina Словенська", jp: "日本語 Японська", kr: "한국어 Корейська", cn: "中文 Китайська", in: "हिन्दी Індійська" })
    // без латиниці на першому місці Hyprland не впізнає SUPER + літера
    readonly property var blind: ["ua", "ru", "by", "bg", "rs", "mk", "kz", "kg", "mn", "tj", "gr", "ge", "am", "il", "ara", "ir", "in", "th"]
    readonly property var flips: [["grp:alt_shift_toggle", "ALT + SHIFT"], ["grp:win_space_toggle", "SUPER + SPACE"], ["grp:ctrl_shift_toggle", "CTRL + SHIFT"], ["grp:caps_toggle", "CAPS LOCK"]]
    property var all: []
    function title(x) { const t = all.find(y => y.l === x.l && y.v === x.v)?.name ?? x.l + (x.v ? " " + x.v : ""), h = (home[x.l] ?? "").split(" ")[0]; return h && !x.v && !t.startsWith(h) ? h + "  ·  " + t : t }

    FileView {
        id: rules; path: "/usr/share/X11/xkb/rules/evdev.lst"; printErrors: false
        // у NixOS загальних тек /usr/share нема, цей список лежить тут
        onLoadFailed: if (path.toString().indexOf("/usr/share") >= 0) path = "/run/current-system/sw/share/X11/xkb/rules/evdev.lst"
        onLoaded: {
            const r = []; let part = ""
            for (const s of text().split("\n")) {
                if (s.startsWith("!")) { part = s.slice(1).trim(); continue }
                const m = s.match(/^\s+(\S+)\s+(.+)$/); if (!m) continue
                if (part === "layout" && m[1] !== "custom") r.push({ l: m[1], v: "", name: m[2] })
                else if (part === "variant") { const k = m[2].match(/^([^:]+):\s*(.+)$/); if (k) r.push({ l: k[1], v: m[1], name: k[2] }) }
            }
            p.all = r
        }
    }
    Process {
        id: ask
        running: true; command: Wm.ctl.concat(["-j", "devices"])
        stdout: StdioCollector { onStreamFinished: try {
            const ks = JSON.parse(text).keyboards, k = ks.find(x => x.main) ?? ks[0], v = (k.variant ?? "").split(",")
            p.list = (k.layout || "us").split(",").map((l, i) => ({ l: l.trim(), v: (v[i] ?? "").trim() }))
            const o = (k.options ?? "").split(",").map(x => x.trim()).filter(x => x)
            p.flip = o.find(x => x.startsWith("grp:")) ?? ""; p.opts = o.filter(x => !x.startsWith("grp:")).join(",")
        } catch (e) {} }
    }
    FileView { id: store; path: Quickshell.shellPath("kb.lua"); blockLoading: true; printErrors: false; onLoaded: p.own = /kb_layout/.test(text()); onSaved: reload.restart() }
    Timer { id: reload; interval: 200; onTriggered: { Wm.reload(); again.restart() } }
    Timer { id: again; interval: 900; onTriggered: ask.running = true }
    function save() {
        if (list.length > 1 && !flip) flip = "grp:alt_shift_toggle"
        const q = JSON.stringify
        own = true
        store.setText("-- пише Driftline, не редагуй\nhl.config({ input = { kb_layout = " + q(list.map(x => x.l).join(",")) + ", kb_variant = " + q(list.map(x => x.v).join(",")) + ", kb_options = " + q([flip, opts].filter(x => x).join(",")) + " } })\n")
    }
    function add(x) { if (list.length > 3) { full = true; return } Sfx.pick(); list = list.concat({ l: x.l, v: x.v }); field.text = ""; save() }
    function drop(i) { if (list.length < 2) return; full = false; list = list.filter((x, j) => j !== i); save() }
    function up(i) { const n = list.slice(); n.splice(i - 1, 0, n.splice(i, 1)[0]); list = n; save() }

    Column {
        y: 62; spacing: 4
        Repeater {
            model: p.list
            Rectangle {
                id: row
                required property var modelData
                required property int index
                width: 776; height: 42; radius: 14; color: Theme.fade(0.08)
                Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 24; radius: 8; color: row.index ? Theme.fade(0.12) : p.cfg.color1; T { anchors.centerIn: parent; text: row.modelData.l.slice(0, 3).toUpperCase(); color: row.index ? Theme.text : Theme.bg; font { pixelSize: 11; bold: true } } }
                T { x: 56; width: 520; anchors.verticalCenter: parent.verticalCenter; text: p.title(row.modelData) }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Btn { visible: row.index > 0; cfg: p.cfg; implicitHeight: 30; label: L.t("Вище"); onClicked: p.up(row.index) }
                    Btn { visible: p.list.length > 1; cfg: p.cfg; implicitHeight: 30; icon: "trash"; onClicked: p.drop(row.index) }
                }
            }
        }
        T { visible: p.odd; height: 24; verticalAlignment: Text.AlignBottom; text: L.t("Постав першою англійську: інакше клавіші SUPER + літера не працюватимуть"); color: "#ff8b96"; font.pixelSize: 12 }
        Rectangle {
            width: 776; height: 42; radius: 14; color: Theme.fade(field.activeFocus ? 0.14 : 0.05)
            TextInput {
                font.family: Theme.face
                KeySound {}
                id: field
                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text; font.pixelSize: 14; maximumLength: 40; selectByMouse: true
                onTextEdited: p.full = false
                onAccepted: if (p.found.length) p.add(p.found[0])
                T { anchors.verticalCenter: parent.verticalCenter; visible: !field.text; opacity: 0.5; text: p.full ? L.t("Більше чотирьох не можна, спершу прибери одну") : L.t("Додати розкладку: почни писати мову") }
            }
        }
        Repeater {
            model: p.found
            Rectangle {
                id: hit
                required property var modelData
                width: 776; height: 42; radius: 14; color: Theme.fade(m.containsMouse ? 0.14 : 0.03)
                T { x: 16; width: 640; anchors.verticalCenter: parent.verticalCenter; text: p.title(hit.modelData) }
                T { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: hit.modelData.l + (hit.modelData.v ? " · " + hit.modelData.v : ""); opacity: 0.45; font.pixelSize: 12 }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: p.add(hit.modelData) }
            }
        }
        Item {
            visible: p.list.length > 1 || p.own; width: 776; height: 84
            T { y: 12; text: p.list.length > 1 ? L.t("Чим перемикати") : ""; opacity: 0.65; font.pixelSize: 12 }
            Row {
                visible: p.list.length > 1; y: 36; spacing: 6
                Repeater { model: p.flips; Btn { required property var modelData; cfg: p.cfg; on: p.flip === modelData[0]; label: modelData[1]; onClicked: { p.flip = modelData[0]; p.save() } } }
            }
            Btn { visible: p.own; cfg: p.cfg; anchors.right: parent.right; y: 36; label: L.t("Як у конфігу Hyprland").replace("Hyprland", Wm.title); onClicked: { p.own = false; store.setText("\n") } }
        }
    }
}
