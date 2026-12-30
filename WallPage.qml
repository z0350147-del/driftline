import QtQuick
import Quickshell.Widgets
import Qt.labs.folderlistmodel

// галерея шпалер
Item {
    id: w
    property var cfg
    signal changed(string key, var value)
    readonly property string dir: cfg.wallpaperDir || Thumbs.walls
    onVisibleChanged: if (visible) Thumbs.warm(dir)
    Row {
        spacing: 8
        Btn { cfg: w.cfg; icon: "palette"; label: L.t("Кольори зі шпалери"); on: w.cfg.matugen; onClicked: w.cfg.matugen ? w.changed("matugen", false) : w.changed("_matugen", true) }
        Btn { cfg: w.cfg; icon: "dice"; label: L.t("Випадкова"); onClicked: w.changed("_wallRandom", true) }
        Btn { cfg: w.cfg; icon: "folder"; label: L.t("Відкрити теку"); onClicked: w.changed("_wallFolder", true) }
        T { anchors.verticalCenter: parent.verticalCenter; leftPadding: 8; opacity: 0.55; text: Thumbs.left > 0 ? L.t("Готую мініатюри, лишилось ") + Thumbs.left : files.count + L.t(" картинок") }
    }
    FolderListModel { id: files; folder: "file://" + w.dir; showDirs: false; caseSensitive: false; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"] }
    T { anchors.centerIn: parent; visible: files.count === 0; text: L.t("Поклади картинки в ") + w.dir; opacity: 0.6 }
    GridView {
        id: grid
        x: -5; y: 46; width: 819; height: parent.height - y; clip: true; cellWidth: 273; cellHeight: 164; cacheBuffer: 400
        model: files; boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: pic
            required property string filePath
            required property int index
            readonly property bool chosen: w.cfg.wallpaper === filePath
            width: 273; height: 164
            transform: Appear { from: 40; delay: (pic.index % 12) * 30; key: w.visible }
            ClippingRectangle {
                anchors.fill: parent; anchors.margins: 5; radius: 20; color: "transparent"
                scale: pm.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                Thumb { anchors.fill: parent; path: pic.filePath; scale: pm.containsMouse ? 1.07 : 1; Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } } }
                Rectangle { anchors.fill: parent; radius: 20; color: "transparent"; border { width: pic.chosen ? 3 : pm.containsMouse ? 2 : 0; color: pic.chosen ? w.cfg.color1 : "#80ffffff" } }
                Rectangle {
                    x: parent.width - 38; y: 12; width: 26; height: 26; radius: 13; color: w.cfg.color1; scale: pic.chosen ? 1 : 0; visible: scale > 0
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                    Icon { anchors.centerIn: parent; width: 15; height: 15; name: "check"; tint: Theme.bg }
                }
            }
            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); w.changed("_setwall", pic.filePath) } }
        }
    }
}
