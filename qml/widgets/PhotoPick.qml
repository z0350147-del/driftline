import QtQuick
import Qt.labs.folderlistmodel
import Quickshell.Widgets
import qs.qml.core

// вибір фото для віджета: теки й мініатюри просто в панелі редактора
Item {
    id: pk
    property var cfg
    property string now             // яке фото стоїть
    property bool open: false
    property string dir
    signal picked(string path)
    readonly property string home: Dirs.home
    onOpenChanged: if (open && !dir) dir = now.startsWith("/") ? up(now) : Dirs.pics
    onDirChanged: { grid.contentY = 0; if (dir) Thumbs.warm(dir) }
    function up(p) { const i = p.lastIndexOf("/"); return i > 0 ? p.slice(0, i) : "/" }
    readonly property var places: [[L.t("Зображення"), Dirs.pics], [L.t("Завантажене"), Dirs.downloads], [L.t("Шпалери"), cfg.wallpaperDir || Thumbs.walls], [L.t("Домівка"), home]]

    Flow {
        id: chips
        width: parent.width; spacing: 6
        Repeater { model: pk.places
            EditKnob { required property var modelData; cfg: pk.cfg; label: modelData[0]; on: pk.dir === modelData[1]; onClicked: pk.dir = modelData[1] } }
    }
    Item {
        id: path
        y: chips.height + 10; width: parent.width; height: 36
        EditKnob { cfg: pk.cfg; icon: "down"; rotation: 180; enabled: pk.dir !== "/"; opacity: enabled ? 1 : 0.35; onClicked: pk.dir = pk.up(pk.dir) }
        Text { x: 48; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideLeft; textFormat: Text.PlainText; color: "#99ffffff"; font.pixelSize: 13
            text: pk.dir === pk.home ? "~" : pk.dir.startsWith(pk.home + "/") ? "~" + pk.dir.slice(pk.home.length) : pk.dir }
    }
    Pics { id: files; dir: pk.open ? pk.dir : ""; showDirs: true; showDirsFirst: true; sortField: FolderListModel.Time }
    Text { visible: pk.open && (files.missing || files.status === FolderListModel.Ready && files.count === 0); anchors.horizontalCenter: parent.horizontalCenter; y: grid.y + 70; width: parent.width - 20; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: L.t("Тут картинок немає. Вибери іншу теку."); color: "#99ffffff"; font.pixelSize: 14 }
    GridView {
        id: grid
        x: -4; y: path.y + 46; width: parent.width + 8; height: parent.height - y; clip: true; cellWidth: Math.floor(width / 4); cellHeight: 100; cacheBuffer: 200
        boundsBehavior: Flickable.StopAtBounds; model: files.missing ? null : files
        delegate: Item {
            id: c
            required property string filePath
            required property string fileName
            required property bool fileIsDir
            readonly property bool sel: pk.now === filePath
            width: grid.cellWidth; height: grid.cellHeight
            ClippingRectangle {
                anchors.fill: parent; anchors.margins: 4; radius: 16; color: cm.containsMouse ? "#2c2c2e" : "#1c1c1e"
                scale: cm.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
                Loader { anchors.fill: parent; active: !c.fileIsDir; sourceComponent: Thumb { path: c.filePath } }
                Icon { visible: c.fileIsDir; anchors.horizontalCenter: parent.horizontalCenter; y: 20; width: 28; height: 28; name: "folder"; tint: pk.cfg.color1 }
                Text { visible: c.fileIsDir; x: 8; y: 60; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText; text: c.fileName; color: "#ffffff"; font.pixelSize: 12 }
                Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border { width: c.sel ? 3 : cm.containsMouse ? 2 : 0; color: c.sel ? pk.cfg.color1 : "#80ffffff" } }
            }
            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); if (c.fileIsDir) pk.dir = c.filePath; else pk.picked(c.filePath) } }
        }
    }
}
