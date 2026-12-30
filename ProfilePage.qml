import Quickshell
import Quickshell.Widgets
import QtQuick
import Qt.labs.folderlistmodel

// профіль: велика картка, ім'я з підписом і фото з мініатюр
Item {
    id: pg
    property var cfg
    signal changed(string key, var value)
    property string dir: "/Pictures/Wallpapers"
    readonly property string full: Quickshell.env("HOME") + dir
    readonly property string who: cfg.nick || Quickshell.env("USER")
    readonly property int hour: new Date().getHours()
    readonly property string hello: hour < 5 ? L.t("Доброї ночі") : hour < 11 ? L.t("Доброго ранку") : hour < 18 ? L.t("Добрий день") : L.t("Добрий вечір")
    onVisibleChanged: if (visible) Thumbs.warm(full)
    onFullChanged: Thumbs.warm(full)

    // ── картка ──
    ClippingRectangle {
        id: hero
        width: 808; height: 186; radius: 26; color: "#141019"
        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 60; smooth: true; source: Thumbs.url(pg.cfg.wallpaper) }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.42 }
        Item {
            id: face
            x: 34; y: 29; width: 128; height: 128
            // світло біжить навколо фото
            Rectangle { anchors.centerIn: parent; width: 140; height: 140; radius: 70; color: "transparent"; border { width: 2; color: Qt.alpha(pg.cfg.color1, 0.35) } }
            Item { anchors.centerIn: parent; width: 140; height: 140; NumberAnimation on rotation { from: 0; to: 360; duration: 9000; loops: Animation.Infinite; running: pg.visible }
                Rectangle { x: 64; y: -5; width: 12; height: 12; radius: 6; color: pg.cfg.color1 } }
            ClippingRectangle {
                id: disc
                anchors.fill: parent; radius: 64; color: Qt.darker(pg.cfg.color1, 2.6)
                T { anchors.centerIn: parent; text: pg.who.charAt(0).toUpperCase(); color: "#ffffff"; font { pixelSize: 52; bold: true } }
                Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 480; source: Thumbs.url(pg.cfg.avatar) }
            }
            readonly property string photo: pg.cfg.avatar
            onPhotoChanged: hop.restart()
            SequentialAnimation { id: hop
                NumberAnimation { target: disc; property: "scale"; to: 0.82; duration: 110; easing.type: Easing.OutCubic }
                NumberAnimation { target: disc; property: "scale"; to: 1; duration: 520; easing.type: Easing.OutElastic } }
        }
        Column {
            x: 200; anchors.verticalCenter: parent.verticalCenter; spacing: 4
            T { text: pg.hello + ","; color: "#ffffff"; opacity: 0.75; font.pixelSize: 15 }
            T { width: 580; text: pg.who; color: "#ffffff"; font { pixelSize: 34; bold: true } }
            T { width: 580; text: pg.cfg.tag || L.t("Тут буде твій підпис"); color: "#ffffff"; opacity: pg.cfg.tag ? 0.85 : 0.5; font.pixelSize: 15 }
        }
    }

    // ── поля ──
    Row {
        y: 200; spacing: 8
        Repeater {
            model: [["nick", L.t("Ім’я"), Quickshell.env("USER")], ["tag", L.t("Підпис"), L.t("Наприклад: i use arch btw")]]
            Rectangle {
                id: line
                required property var modelData
                width: 400; height: 52; radius: 18; color: Theme.fade(field.activeFocus ? 0.12 : 0.06)
                border { width: field.activeFocus ? 2 : 0; color: pg.cfg.color1 }
                Behavior on color { ColorAnimation { duration: 160 } }
                T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: line.modelData[1]; opacity: 0.55 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: field.forceActiveFocus() }
                TextInput {
                    KeySound {}
                    id: field
                    x: 84; width: parent.width - 100; height: parent.height
                    verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
                    color: Theme.text; font.pixelSize: 16; maximumLength: 30
                    function commit() { delay.stop(); if (text !== pg.cfg[line.modelData[0]]) pg.changed(line.modelData[0], text) }
                    // поки пишеш, збережене значення не перетирає поле
                    Binding on text { when: !field.activeFocus; value: pg.cfg[line.modelData[0]] ?? ""; restoreMode: Binding.RestoreNone }
                    onTextEdited: delay.restart()
                    onEditingFinished: commit()
                    Timer { id: delay; interval: 600; onTriggered: field.commit() }
                    T { visible: !field.text; anchors.verticalCenter: parent.verticalCenter; text: line.modelData[2]; font.pixelSize: 16; opacity: 0.3 }
                }
            }
        }
    }

    // ── фото ──
    Item {
        y: 268; width: 808; height: 42
        T { anchors.verticalCenter: parent.verticalCenter; x: 4; text: L.t("Фото"); font { pixelSize: 16; bold: true } }
        Segment { x: 62; cfg: pg.cfg; value: pg.dir; onPicked: d => pg.dir = d; model: [[L.t("Шпалери"), "/Pictures/Wallpapers"], [L.t("Зображення"), "/Pictures"], [L.t("Завантаження"), "/Downloads"], [L.t("Знімки"), "/Pictures/Screenshots"]] }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            T { anchors.verticalCenter: parent.verticalCenter; visible: Thumbs.left > 0; text: L.t("ще ") + Thumbs.left; opacity: 0.55 }
            Btn { cfg: pg.cfg; visible: pg.cfg.avatar !== ""; label: L.t("Без фото"); onClicked: pg.changed("avatar", "") }
        }
    }
    FolderListModel { id: photos; folder: "file://" + pg.full; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]; showDirs: false; caseSensitive: false; sortField: FolderListModel.Time }
    T { anchors.horizontalCenter: parent.horizontalCenter; y: 420; visible: photos.count === 0; text: L.t("Тут картинок немає. Вибери іншу теку."); opacity: 0.6 }
    GridView {
        x: -4; y: 322; width: 816; height: parent.height - y; clip: true; cellWidth: 102; cellHeight: 102; cacheBuffer: 300
        model: photos; boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: ava
            required property string filePath
            required property int index
            readonly property bool chosen: pg.cfg.avatar === filePath
            width: 102; height: 102
            transform: Appear { from: 26; delay: (ava.index % 24) * 14; key: pg.visible }
            ClippingRectangle {
                anchors.centerIn: parent; width: 88; height: 88; radius: 44; color: "transparent"
                scale: am.pressed ? 0.9 : am.containsMouse || ava.chosen ? 1.06 : 1
                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                Thumb { anchors.fill: parent; path: ava.filePath }
                Rectangle { anchors.fill: parent; radius: 44; color: "transparent"; border { width: ava.chosen ? 4 : am.containsMouse ? 2 : 0; color: ava.chosen ? pg.cfg.color1 : "#80ffffff" } }
            }
            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); pg.changed("avatar", ava.filePath) } }
        }
    }
}
