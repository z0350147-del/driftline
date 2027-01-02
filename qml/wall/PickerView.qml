import QtQuick
import Qt.labs.folderlistmodel
import Quickshell.Widgets
import qs.qml.core

Rectangle {
    id: view
    property var cfg
    property string folder
    signal picked(string path)
    signal closed()
    width: 1488; height: 680
    radius: 40; color: "#000000"
    function grab() { grid.forceActiveFocus() }
    function choose(i) { if (i >= 0 && i < files.count) picked(files.get(i, "filePath")) }

    MouseArea { anchors.fill: parent }
    FolderListModel {
        id: files
        folder: "file://" + view.folder
        showDirs: false; caseSensitive: false
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
    }

    T { x: 34; y: 24; text: L.t("Шпалери"); font { pixelSize: 28; bold: true } }
    T { x: 34; y: 62; text: files.count + L.t(" шт. · стрілки та Enter, Esc закрити"); opacity: 0.55 }

    component Pill: Rectangle {
        id: pill
        property string label
        signal clicked()
        width: caption.width + 36; height: 40; radius: 20
        color: ph.containsMouse ? "#3a3a3c" : "#2c2c2e"
        scale: ph.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } }
        T { id: caption; anchors.centerIn: parent; text: pill.label; font.bold: true }
        MouseArea { id: ph; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); pill.clicked() } }
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 28; y: 30; spacing: 10
        Pill { label: L.t("Випадкова"); onClicked: { grid.currentIndex = Math.floor(Math.random() * files.count); view.choose(grid.currentIndex) } }
        Pill { label: L.t("Закрити"); onClicked: view.closed() }
    }

    T { anchors.centerIn: parent; visible: files.count === 0; text: L.t("Поклади картинки в ") + view.folder }

    GridView {
        id: grid
        x: 24; y: 100; width: 1440; height: 562
        cellWidth: 360; cellHeight: 214; clip: true
        model: files
        boundsBehavior: Flickable.StopAtBounds
        Keys.onEscapePressed: view.closed()
        Keys.onReturnPressed: view.choose(currentIndex)
        delegate: Item {
            id: cell
            required property string filePath
            required property int index
            readonly property bool picked: view.cfg.wallpaper === filePath
            readonly property bool focused: GridView.isCurrentItem
            width: 360; height: 214
            transform: Appear { from: 40; delay: (cell.index % 12) * 35 }

            // росте тільки картка, сусіди не рухаються
            ClippingRectangle {
                anchors.fill: parent; anchors.margins: 9; radius: 22; color: "#1c1c1e"
                scale: tap.pressed ? 0.95 : cell.focused ? 1.04 : 1
                Behavior on scale { NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } }
                Thumb { anchors.fill: parent; path: cell.filePath }
                Rectangle {
                    anchors.fill: parent; radius: 22; color: "transparent"
                    border { width: cell.picked ? 4 : cell.focused ? 2 : 0; color: cell.picked ? view.cfg.color1 : "#ffffff" }
                }
                Rectangle {
                    anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 10
                    width: 28; height: 28; radius: 14; color: view.cfg.color1
                    scale: cell.picked ? 1 : 0; visible: scale > 0
                    Behavior on scale { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
                    T { anchors.centerIn: parent; text: "✓"; color: "#000000"; font.bold: true }
                }
            }
            MouseArea {
                id: tap
                anchors.fill: parent; hoverEnabled: true
                onEntered: grid.currentIndex = cell.index
                onClicked: { Sfx.pick(); view.choose(cell.index) }
            }
        }
    }
}
