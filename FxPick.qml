import QtQuick
import Quickshell.Widgets
import Qt.labs.folderlistmodel

// переходи між шпалерами живими плитками: вибрана грає сама, решта під курсором
Grid {
    id: g
    property var cfg
    signal picked(string kind)
    columns: 4; spacing: 10
    Component.onCompleted: Thumbs.warm(cfg.wallpaperDir || Thumbs.walls)
    readonly property string one: Thumbs.url(cfg.wallpaper)
    readonly property string two: {
        for (let i = 0; i < near.count && i < 40; i++) { const f = near.get(i, "filePath"); if (f !== cfg.wallpaper && Thumbs.map[f]) return Thumbs.url(f) }
        return one
    }
    FolderListModel { id: near; folder: "file://" + (g.cfg.wallpaperDir || Thumbs.walls); nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]; showDirs: false; caseSensitive: false }
    Repeater {
        model: SettingsKit.fx
        Item {
            id: tile
            required property var modelData
            readonly property bool sel: g.cfg.wallAnim === modelData[1]
            width: 186.5; height: 154
            ClippingRectangle {
                width: parent.width; height: 118; radius: 18; color: Theme.fade(0.08)
                scale: tm.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                WallFx {
                    id: fx
                    anchors.fill: parent; kind: tile.modelData[1]; accent: g.cfg.color1; ms: 1100
                    property bool other: false
                    source: other ? g.two : g.one
                    Timer { interval: 1900; repeat: true; triggeredOnStart: true; running: fx.visible && (tm.containsMouse || tile.sel) && g.one !== g.two; onTriggered: fx.other = !fx.other }
                }
                Rectangle { anchors.fill: parent; radius: 18; color: "transparent"; border { width: tile.sel ? 3 : tm.containsMouse ? 2 : 0; color: tile.sel ? g.cfg.color1 : "#80ffffff" } }
                Rectangle {
                    x: parent.width - 34; y: 10; width: 24; height: 24; radius: 12; color: g.cfg.color1; scale: tile.sel ? 1 : 0; visible: scale > 0
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                    Icon { anchors.centerIn: parent; width: 14; height: 14; name: "check"; tint: Theme.bg }
                }
            }
            T { anchors.horizontalCenter: parent.horizontalCenter; y: 125; text: tile.modelData[0]; font.bold: tile.sel; opacity: tile.sel ? 1 : 0.7 }
            MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); g.picked(tile.modelData[1]) } }
        }
    }
}
