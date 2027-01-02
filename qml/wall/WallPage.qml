import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.qml.core

// галерея шпалер
Item {
    id: w
    property var cfg
    signal changed(string key, var value)
    readonly property string dir: cfg.wallpaperDir || Thumbs.walls
    property bool loved: false
    onVisibleChanged: if (visible) { Thumbs.warm(dir); Favs.check(dir); Addons.lookWalls(dir) }
    Row {
        id: top
        spacing: 8
        Segment { cfg: w.cfg; value: w.loved; model: [[L.t("Усі"), false], [L.t("Улюблені"), true]]; onPicked: v => { w.loved = v; grid.contentY = 0 } }
        Btn { anchors.verticalCenter: parent.verticalCenter; cfg: w.cfg; icon: "palette"; label: w.cfg.matugen ? L.t("Кольори: зі шпалери") : L.t("Кольори: свої"); on: w.cfg.matugen; onClicked: w.cfg.matugen ? w.changed("matugen", false) : w.changed("_matugen", true) }
        Btn { anchors.verticalCenter: parent.verticalCenter; cfg: w.cfg; icon: "dice"; label: L.t("Випадкова"); onClicked: {
            if (!w.loved) { w.changed("_wallRandom", true); return }
            const l = Favs.list.filter(p => p !== w.cfg.wallpaper)
            if (l.length) w.changed("_setwall", l[Math.floor(Math.random() * l.length)])
        } }
        Btn { anchors.verticalCenter: parent.verticalCenter; cfg: w.cfg; icon: "folder"; label: L.t("Відкрити теку"); onClicked: w.changed("_wallFolder", true) }
        Btn { visible: Addons.walls === "new" || Addons.wallBusy; anchors.verticalCenter: parent.verticalCenter; cfg: w.cfg; icon: "down"; on: !Addons.wallBusy; label: Addons.wallBusy ? L.t("Завантажую…") : Addons.wallBad ? L.t("Не вийшло, ще раз") : L.t("30 шпалер, 41 МБ"); onClicked: Addons.getWalls() }
    }
    T { x: top.width + 12; width: Math.max(0, 808 - x); visible: width > 60; height: 42; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; opacity: 0.55; text: Thumbs.left > 0 ? L.t("Готую мініатюри, лишилось ") + Thumbs.left : grid.count + L.t(" картинок") }
    Pics { id: files; dir: w.dir }
    ScriptModel { id: favs; values: Favs.list }
    T { anchors.centerIn: parent; visible: grid.count === 0; text: w.loved ? L.t("Наведи на шпалеру й натисни серце") : L.t("Поклади картинки в ") + w.dir; opacity: 0.6 }
    GridView {
        id: grid
        x: -5; y: 50; width: 819; height: parent.height - y; clip: true; cellWidth: 273; cellHeight: 164; cacheBuffer: 400
        model: w.loved ? favs : files; boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: pic
            required property var model
            readonly property string filePath: w.loved ? model.modelData ?? "" : model.filePath ?? ""
            readonly property bool loved: Favs.has(filePath)
            required property int index
            readonly property bool chosen: w.cfg.wallpaper === filePath
            width: 273; height: 164
            transform: Appear { from: 40; delay: (pic.index % 12) * 30; key: w.visible }
            ClippingRectangle {
                anchors.fill: parent; anchors.margins: 5; radius: 20; color: "transparent"
                scale: pm.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                Thumb { anchors.fill: parent; path: pic.filePath; scale: pm.containsMouse ? 1.07 : 1; Behavior on scale { NumberAnimation { duration: 420 * Load.k; easing.type: Easing.OutCubic } } }
                Rectangle { anchors.fill: parent; radius: 20; color: "transparent"; border { width: pic.chosen ? 3 : pm.containsMouse ? 2 : 0; color: pic.chosen ? w.cfg.color1 : "#80ffffff" } }
                Rectangle {
                    x: parent.width - 38; y: 12; width: 26; height: 26; radius: 13; color: w.cfg.color1; scale: pic.chosen ? 1 : 0; visible: scale > 0
                    Behavior on scale { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
                    Icon { anchors.centerIn: parent; width: 15; height: 15; name: "check"; tint: Theme.bg }
                }
            }
            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); w.changed("_setwall", pic.filePath) } }
            Rectangle {
                x: 17; y: 17; width: 30; height: 30; radius: 15; color: "#99000000"
                opacity: pic.loved || pm.containsMouse ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 150 * Load.k } }
                Icon { anchors.centerIn: parent; width: 16; height: 16; name: "heart"; solid: pic.loved; tint: pic.loved ? w.cfg.color1 : "#ffffff" }
                MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); Favs.toggle(pic.filePath) } }
            }
        }
    }
}
