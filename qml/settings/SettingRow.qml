import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core
import qs.qml.lock
import qs.qml.wall

// один пункт налаштувань; o описаний у SettingsKit
Rectangle {
    id: card
    property var cfg
    property var o: ({})
    required property int index
    property bool first: false
    property bool last: false
    property string from             // під час пошуку: назва сторінки
    signal changed(string key, var value)

    readonly property bool head: o.type === "head"
    readonly property bool sw: o.type === "toggle" || o.type === "flag" || o.type === "widget"
    readonly property bool on: o.type === "widget" ? cfg.widgets.some(w => w.type === o.key) : o.type === "flag" ? cfg[o.key] === true : o.type === "toggle" && cfg.columns.indexOf(o.key) >= 0
    readonly property bool wide: o.type === "fx" || o.type === "lockpick" || o.type === "passpick" || o.type === "calsync" || o.type === "city" || o.type === "layouts" || o.type === "menutabs" || o.type === "voices" || o.type === "fonts" || o.type === "droppick" || o.type === "spaces" || o.type === "power" || o.type === "games" || o.type === "when"
    readonly property var stock: SettingsKit.base[o.key]
    readonly property bool touched: stock !== undefined && !wide && (typeof stock === "number" ? Math.abs(cfg[o.key] - stock) > 0.001 : cfg[o.key] !== stock)
    readonly property string sub: o.type === "city" ? L.t("Зараз: ") + L.t(cfg.city) : (from ? from + (o.sub ? "  ·  " : "") : "") + (o.sub ?? "")
    function flip() {
        Sfx.play(on ? "off" : "on")
        if (o.type === "widget") { changed("_widget", o.key); return }
        if (o.type === "flag") { changed(o.key, !on); return }
        const a = Array.from(cfg.columns)
        changed("columns", on ? a.filter(c => c !== o.key) : a.concat(o.key))
    }
    width: 808; height: head ? 34 : o.type === "lockpick" ? 150 : o.type === "passpick" ? 290 : o.type === "calsync" ? (sync.item?.tall ?? 200) : o.type === "city" ? (town.item?.tall ?? 118) : o.type === "layouts" ? (boards.item?.tall ?? 200) : o.type === "menutabs" ? (bar.item?.tall ?? 398) : o.type === "voices" ? (choir.item?.tall ?? 260) : o.type === "fonts" ? (type.item?.tall ?? 290) : o.type === "power" ? 250 : o.type === "when" ? 272 : o.type === "games" ? (played.item?.tall ?? 120) : o.type === "droppick" ? 250 : o.type === "spaces" ? (moves.item?.tall ?? 570) : o.type === "fx" ? 674 : o.type === "saved" ? 82 : 54
    topLeftRadius: first ? 18 : 4; topRightRadius: topLeftRadius
    bottomLeftRadius: last ? 18 : 4; bottomRightRadius: bottomLeftRadius
    color: head ? "transparent" : hover.hovered && !wide ? Theme.fade(0.1) : Theme.fade(0.055)
    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
    HoverHandler { id: hover }

    opacity: 0
    transform: Translate { id: shift; y: 18 }
    SequentialAnimation {
        running: true
        PauseAnimation { duration: Math.max(0, Math.min(card.index, 12)) * 18 * Load.k }
        ParallelAnimation {
            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 220 * Load.k }
            NumberAnimation { target: shift; property: "y"; to: 0; duration: 420 * Load.k; easing.type: Load.back; easing.overshoot: 1.1 }
        }
    }
    MouseArea { anchors.fill: parent; enabled: card.sw || card.more && !card.wide; onClicked: { if (card.sw) card.flip(); else { Sfx.pick(); SettingsKit.unfold(card.o) } } }
    // підпункт: відступ і риска ліворуч, щоб було видно, чий він
    readonly property bool kid: !!o.of && from === ""
    readonly property bool more: from === "" && !head && SettingsKit.kids(o, cfg)
    readonly property bool unfolded: SettingsKit.opened[SettingsKit.id(o)] === true
    Rectangle { visible: card.kid; x: 20; y: 12; width: 3; height: parent.height - 24; radius: 1.5; color: card.cfg.color1; opacity: 0.55 }
    More { visible: card.more && card.wide; anchors.right: parent.right; anchors.rightMargin: 14; y: 14; z: 1; accent: card.cfg.color1; open: card.unfolded; onClicked: SettingsKit.unfold(card.o) }

    // ── назва, пояснення, «як було» ──
    readonly property real inset: o.type === "saved" ? 146 : kid ? 38 : 20
    readonly property bool solo: !head && !wide && sub === ""
    T {
        id: title
        x: card.head ? 6 : card.inset; y: card.head ? 11 : card.wide ? 14 : card.solo ? (card.height - height) / 2 : card.height / 2 - 19
        text: card.o.title ?? ""; font { pixelSize: card.head ? 12 : card.wide ? 15 : 14; bold: true } opacity: card.head ? 0.55 : 1
    }
    T { x: card.inset; y: card.wide ? 36 : card.height / 2 + 2; visible: !card.head && card.sub !== ""; width: Math.max(120, 808 - card.inset - 34 - side.width); text: card.sub; font.pixelSize: 12; opacity: 0.6 }
    Rectangle {
        x: title.x + title.width + 10; y: title.y - 1; width: 22; height: 22; radius: 11; color: Theme.fade(rm.containsMouse ? 0.2 : 0.09)
        scale: card.touched && hover.hovered ? 1 : 0; visible: scale > 0
        Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
        Icon { anchors.centerIn: parent; width: 13; height: 13; name: "restart" }
        MouseArea { id: rm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: { Sfx.pick(); card.changed(card.o.key, card.stock) } }
        Rectangle { visible: rm.containsMouse; x: 28; anchors.verticalCenter: parent.verticalCenter; width: rt.implicitWidth + 18; height: 24; radius: 12; color: Theme.text; z: 5; T { id: rt; anchors.centerIn: parent; text: L.t("Як було спочатку"); color: Theme.bg; font.pixelSize: 11 } }
    }

    // ── керування праворуч ──
    Row {
        id: side
        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 10
        visible: !card.head && !card.wide
        More { visible: card.more; anchors.verticalCenter: parent.verticalCenter; accent: card.cfg.color1; open: card.unfolded; onClicked: SettingsKit.unfold(card.o) }
        Loader {
            active: card.o.type === "choice" || card.o.type === "preset"; visible: active
            sourceComponent: Segment {
                tall: 28
                cfg: card.cfg
                model: card.o.choices ?? [[L.t("Спокійно"), 300], [L.t("Жваво"), 450], [L.t("Пружно"), 600]]
                value: card.cfg[card.o.key ?? "animationMs"]
                onPicked: v => { if (card.o.type === "preset") { card.changed("animationMs", v); card.changed("overshoot", v === 300 ? 0 : v === 450 ? 1.1 : 2.2) } else card.changed(card.o.key, v) }
            }
        }
        Btn { visible: card.o.type === "button" || card.o.type === "saved"; cfg: card.cfg; on: true; label: card.o.action ?? L.t("Застосувати"); onClicked: card.changed(card.o.key ?? "_presetLoad", card.o.index) }
        Btn { visible: card.o.type === "saved"; cfg: card.cfg; icon: "trash"; onClicked: card.changed("_presetDel", card.o.index) }
        Loader {
            active: card.o.type === "slider"; visible: active; anchors.verticalCenter: parent.verticalCenter
            sourceComponent: Row {
                spacing: 14
                Slide {
                    cfg: card.cfg; width: 240; anchors.verticalCenter: parent.verticalCenter
                    value: (card.cfg[card.o.key] - card.o.min) / (card.o.max - card.o.min)
                    onMoved: v => card.changed(card.o.key, Number((card.o.min + v * (card.o.max - card.o.min)).toFixed(card.o.dec)))
                }
                Rectangle {
                    width: 72; height: 28; radius: 14; color: Theme.fade(0.08); anchors.verticalCenter: parent.verticalCenter
                    property real n: Number(card.cfg[card.o.key])
                    Behavior on n { SmoothedAnimation { velocity: -1; duration: 160 * Load.k } }
                    T { anchors.centerIn: parent; font.bold: true; text: parent.n === 0 && card.o.zero ? card.o.zero : card.o.max <= 1 ? Math.round(parent.n * 100) + "%" : parent.n.toFixed(card.o.dec) + (card.o.unit ? " " + card.o.unit : "") }
                }
            }
        }
        Rectangle {
            visible: card.sw; anchors.verticalCenter: parent.verticalCenter
            width: 46; height: 26; radius: 13; color: card.on ? card.cfg.color1 : Theme.fade(0.16)
            Behavior on color { ColorAnimation { duration: 220 * Load.k } }
            // кулька тягнеться краплею, поки їде
            Rectangle {
                property real a: card.on ? 23 : 3
                property real b: a
                Behavior on a { NumberAnimation { duration: 170 * Load.k; easing.type: Easing.OutCubic } }
                Behavior on b { NumberAnimation { duration: 340 * Load.k; easing.type: Load.back } }
                y: 3; x: Math.min(a, b); width: 20 + Math.abs(a - b); height: 20; radius: 10; color: card.on ? Theme.bg : Theme.text
            }
        }
        Row {
            visible: card.o.type === "stepper"; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Btn { cfg: card.cfg; width: 34; label: "−"; onClicked: card.changed("workspaces", Math.max(3, card.cfg.workspaces - 1)) }
            T { width: 22; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: card.cfg.workspaces; font { pixelSize: 16; bold: true } }
            Btn { cfg: card.cfg; width: 34; label: "+"; onClicked: card.changed("workspaces", Math.min(10, card.cfg.workspaces + 1)) }
        }
    }

    // ── збережений вигляд: шпалера й кольори ──
    Loader {
        active: card.o.type === "saved"; x: 12; y: 9
        sourceComponent: ClippingRectangle {
            width: 118; height: 64; radius: 14; color: "#" + String(card.o.look?.[1] ?? "000000").slice(-6)
            Thumb { anchors.fill: parent; path: card.o.look?.[0] ?? "" }
            Row { x: 8; y: 40; spacing: -5; Repeater { model: [card.o.look?.[2] ?? "#ffffff", card.o.look?.[3] ?? "#ffffff", "#" + String(card.o.look?.[1] ?? "000000").slice(-6)]; Rectangle { required property var modelData; width: 17; height: 17; radius: 8.5; color: modelData; border { width: 1.5; color: "#ffffff" } } } }
        }
    }
    // ── переходи шпалер: наведи й побачиш ──
    Loader {
        asynchronous: true; active: card.o.type === "fx"; x: 16; y: 14
        sourceComponent: FxPick { cfg: card.cfg; onPicked: k => card.changed("wallAnim", k) }
    }
    // ── як виглядає набраний пароль ──
    Loader { id: boards; active: card.o.type === "layouts"; x: 16; sourceComponent: LayoutPick { cfg: card.cfg } }
    Loader { id: choir; active: card.o.type === "voices"; x: 16; sourceComponent: VoicePick { cfg: card.cfg; onChanged: (k, v) => card.changed(k, v) } }
    Loader { id: type; active: card.o.type === "fonts"; x: 16; sourceComponent: FontPick { cfg: card.cfg; onPicked: k => card.changed("face", k) } }
    Loader { active: card.o.type === "droppick"; x: 16; sourceComponent: DropPick { cfg: card.cfg; onChanged: (k, v) => card.changed(k, v) } }
    Loader { active: card.o.type === "power"; x: 16; sourceComponent: PowerPick { cfg: card.cfg; onPicked: k => card.changed("power", k) } }
    Loader { active: card.o.type === "when"; x: 16; sourceComponent: WhenPick { cfg: card.cfg; onPicked: k => card.changed("gameWhen", k) } }
    Loader { id: played; active: card.o.type === "games"; x: 16; sourceComponent: GamePick { cfg: card.cfg; onChanged: (k, v) => card.changed(k, v) } }
    Loader { id: bar; active: card.o.type === "menutabs"; x: 16; sourceComponent: MenuTabs { cfg: card.cfg; onChanged: (k, v) => card.changed(k, v) } }
    Loader { id: moves; active: card.o.type === "spaces"; x: 16; sourceComponent: SpacePick { cfg: card.cfg; onChanged: (k, v) => card.changed(k, v) } }
    Loader { id: town; active: card.o.type === "city"; x: 16; sourceComponent: CityPick { cfg: card.cfg; onPicked: p => card.changed("_place", p) } }
    Loader { asynchronous: true; active: card.o.type === "passpick"; x: 16; y: 62; sourceComponent: PassPick { cfg: card.cfg; onPicked: k => card.changed("lockPass", k) } }
    Loader { id: sync; active: card.o.type === "calsync"; sourceComponent: CalSync { cfg: card.cfg } }
    Loader {
        asynchronous: true; active: card.o.type === "lockpick"
        x: 16; y: 54; width: 776; height: 82
        // заокруглений край, а коліщатко ловимо самі: ListView не гортає боком
        sourceComponent: ClippingRectangle {
            radius: 16; color: "transparent"
            ListView {
                id: strip
                anchors.fill: parent; orientation: ListView.Horizontal; spacing: 10
                Component.onCompleted: Thumbs.warm(card.cfg.wallpaperDir || Thumbs.walls)
                model: Pics { dir: card.cfg.wallpaperDir || Thumbs.walls }
                header: Item { width: desk.width + 12; height: 80; Btn { id: desk; anchors.verticalCenter: parent.verticalCenter; cfg: card.cfg; label: L.t("Як на робочому столі"); on: !card.cfg.lockWall; onClicked: card.changed("lockWall", "") } }
                delegate: ClippingRectangle {
                    id: lp
                    required property string filePath
                    width: 138; height: 80; radius: 16; color: "transparent"
                    Thumb { anchors.fill: parent; path: lp.filePath; scale: lm.containsMouse ? 1.08 : 1; Behavior on scale { NumberAnimation { duration: 300 * Load.k; easing.type: Easing.OutCubic } } }
                    Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border { width: card.cfg.lockWall === lp.filePath ? 3 : 0; color: card.cfg.color1 } }
                    MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); card.changed("lockWall", lp.filePath) } }
                }
            }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: w => strip.contentX = Math.max(strip.originX, Math.min(strip.originX + Math.max(0, strip.contentWidth - strip.width), strip.contentX - w.angleDelta.y)) }
        }
    }
    T { visible: card.o.type === "lockpick"; x: title.x + title.width + 14; y: 16; text: L.t("Коліщатко гортає"); font.pixelSize: 12; opacity: 0.5 }
}
