import QtQuick
import Quickshell.Widgets
import qs.qml.core

// зменшене головне меню: ті самі вкладки й блоки, що й у справжньому. Клац по вкладці показує її
ClippingRectangle {
    id: p
    property var cfg
    property int tab: 0
    readonly property var tabs: MenuKit.order(cfg).filter(id => MenuKit.shown(cfg, id))
    readonly property real tabW: 620 / tabs.length
    readonly property color tile: Theme.alt("#1c1c1e", Theme.fade(0.07))
    readonly property color soft: Theme.alt("#3a3a3c", Theme.fade(0.18))
    readonly property int main: Math.max(0, under - 8) + (has("system") ? under ? 36 : 28 : 0) + (has("status") ? 16 : 0)
    function has(k) { return cfg.columns.indexOf(k) >= 0 }
    onTabsChanged: if (tabs.indexOf(tab) < 0) tab = tabs[0] ?? 0
    readonly property int under: has("controls") || has("media") ? 94 : 0
    radius: 24; color: "#141019"
    Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; source: Thumbs.url(p.cfg.wallpaper); opacity: 0.85 }

    component Tile: Rectangle { radius: 20; color: p.tile }
    component Dot: Rectangle {
        property string icon
        property bool on: false
        width: 26; height: 26; radius: 13; color: on ? p.cfg.color1 : Theme.fade(0.12)
        Icon { anchors.centerIn: parent; width: 13; height: 13; name: parent.icon; tint: parent.on ? Theme.alt("#000000", Theme.bg) : Theme.text }
    }
    component Glide: NumberAnimation { duration: 320; easing.type: Easing.OutCubic }

    Rectangle {
        id: menu
        property real at: p.cfg.islandPos === "left" ? 0 : p.cfg.islandPos === "right" ? 1 : 0.5
        x: 12 + (parent.width - width - 24) * at; y: 8; width: 644; clip: true
        height: 12 + 34 + (p.tabs.length > 1 ? 34 : 0) + 8 + (p.tab === 0 ? p.main : 138) + 12
        radius: Math.min(p.cfg.radius * 0.7, 30); color: Theme.skin(p.cfg.islandColor, p.cfg.color1)
        Behavior on at { NumberAnimation { duration: 500 * Load.k; easing.type: Load.back } }
        Behavior on height { Glide {} }

        // ── верх ──
        T { x: 20; y: 11; text: "12:45"; font { pixelSize: 27; bold: true } }
        T { x: 104; y: 14; text: L.loc.toString(new Date(), "d MMMM"); font { pixelSize: 11; bold: true } }
        T { x: 104; y: 28; text: "6°"; font.pixelSize: 10; opacity: 0.55 }
        Row { anchors { right: parent.right; rightMargin: 18 } y: 14; spacing: 12; Repeater { model: ["timer", "shot", "image", "apps", "tune"]; Dot { required property string modelData; icon: modelData } } }

        // ── вкладки ──
        Item {
            x: 12; y: 52; width: 620; height: 28; opacity: p.tabs.length > 1 ? 1 : 0; Behavior on opacity { Glide {} }
            Rectangle { anchors.fill: parent; radius: 14; color: p.tile }
            Rectangle {
                x: Math.max(0, p.tabs.indexOf(p.tab)) * p.tabW + 2; y: 2; width: p.tabW - 4; height: 24; radius: 12; color: Theme.alt("#48484a", Theme.fade(0.16))
                Behavior on x { Glide {} } Behavior on width { Glide {} }
            }
            Repeater {
                model: MenuKit.stock
                Item {
                    id: cell
                    required property int modelData
                    readonly property int spot: p.tabs.indexOf(modelData)
                    readonly property bool now: p.tab === modelData
                    x: Math.max(0, spot) * p.tabW; width: p.tabW; height: 28; opacity: spot < 0 ? 0 : 1; visible: opacity > 0
                    Behavior on x { enabled: cell.visible; Glide {} } Behavior on width { enabled: cell.visible; Glide {} } Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
                    T { x: 6; width: parent.width - 12; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8
                        text: MenuKit.name(cell.modelData); font { pixelSize: 11; bold: cell.now } opacity: cell.now ? 1 : 0.6 }
                    MouseArea { anchors.fill: parent; enabled: cell.spot >= 0; cursorShape: Qt.PointingHandCursor; onClicked: { if (!cell.now) Sfx.pick(); p.tab = cell.modelData } }
                }
            }
        }

        // ── головна ──
        Item {
            id: home
            x: 12; y: p.tabs.length > 1 ? 88 : 54; width: 620; height: 138
            opacity: p.tab === 0 ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } Behavior on y { Glide {} }
            readonly property int lead: p.has("controls") ? p.has("media") ? 142 : 396 : 0
            Tile {
                width: p.has("media") ? 134 : 388; height: 86; Behavior on width { Glide {} } opacity: p.has("controls") ? 1 : 0; Behavior on opacity { Glide {} }
                Grid { anchors.centerIn: parent; columns: 3; columnSpacing: 12; rowSpacing: 10; Repeater { model: ["net", "bt", "shield", "moon", "sun", "half"]; Dot { required property string modelData; required property int index; icon: modelData; on: index === 0 } } }
            }
            Tile {
                x: home.lead; width: p.has("controls") ? 340 : 620; height: 86; Behavior on width { Glide {} } opacity: p.has("media") ? 1 : 0; Behavior on opacity { Glide {} } Behavior on x { Glide {} }
                Rectangle { x: 12; y: 12; width: 38; height: 38; radius: 10; color: p.soft; Icon { anchors.centerIn: parent; width: 18; height: 18; name: "note" } }
                Rectangle { x: 62; y: 20; width: 120; height: 8; radius: 4; color: Theme.fade(0.7) }
                Rectangle { x: 62; y: 35; width: 76; height: 6; radius: 3; color: Theme.fade(0.25) }
                Rectangle { x: 12; y: 62; width: parent.width - 144; height: 5; radius: 2.5; color: p.soft; Rectangle { width: 88; height: 5; radius: 2.5; color: p.cfg.color1 } }
                Row { anchors { right: parent.right; rightMargin: 14 } y: 51; spacing: 7; Dot { icon: "prev" } Dot { width: 36; icon: "play"; on: true } Dot { icon: "next" } }
            }
            Tile {
                id: tide
                x: home.lead + (p.has("media") ? 348 : 0); width: p.has("media") ? 48 : 108; height: 86; clip: true; Behavior on x { Glide {} } Behavior on width { Glide {} }
                opacity: p.has("controls") ? 1 : 0; Behavior on opacity { Glide {} }
                Rectangle { y: 36; width: parent.width; height: 50; bottomLeftRadius: parent.radius; bottomRightRadius: parent.radius; color: p.cfg.color1 }
                Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 62; width: 16; height: 16; name: "volume"; tint: Theme.alt("#000000", Theme.bg) }
            }
            Repeater { model: ["keys", "volume"]; Tile { required property string modelData; required property int index; x: tide.x + tide.width + 8; y: index * 47; width: p.has("media") ? 74 : 108; opacity: tide.opacity; height: 39; Dot { anchors.centerIn: parent; icon: parent.modelData } } }
            Repeater {
                model: [[L.t("Процесор"), 0.34], [L.t("Відеокарта"), 0.18], [L.t("Памʼять"), 0.52], [L.t("Диск"), 0.7]]
                Tile {
                    required property var modelData
                    required property int index
                    x: index * 157; y: p.under; Behavior on y { Glide {} } width: 149; height: 28; radius: 10; opacity: p.has("system") ? 1 : 0; Behavior on opacity { Glide {} }
                    T { x: 10; y: 5; width: 90; text: parent.modelData[0]; font.pixelSize: 9; opacity: 0.6 }
                    T { anchors { right: parent.right; rightMargin: 10 } y: 4; text: Math.round(parent.modelData[1] * 100) + "%"; font { pixelSize: 10; bold: true } }
                    Rectangle { x: 10; y: 21; width: 129; height: 3; radius: 1.5; color: p.soft; Rectangle { width: parent.width * parent.parent.modelData[1]; height: 3; radius: 1.5; color: p.cfg.color1 } }
                }
            }
            T { x: 8; y: p.under - 3 + (p.has("system") ? 36 : 0); text: L.t("Нових сповіщень немає"); font.pixelSize: 9; opacity: p.has("status") ? 0.5 : 0; Behavior on opacity { Glide {} } Behavior on y { Glide {} } }
        }

        // ── решта вкладок ──
        Tile {
            x: 12; y: home.y; width: 620; height: 138; opacity: p.tab === 0 ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } }
            Column {
                anchors.centerIn: parent; spacing: 8
                Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40; name: MenuKit.icons[p.tab] ?? "menu"; tint: p.cfg.color1 }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: MenuKit.name(p.tab); font { pixelSize: 14; bold: true } }
            }
        }
    }
}
