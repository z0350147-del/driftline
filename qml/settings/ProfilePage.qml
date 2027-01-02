import Quickshell
import Quickshell.Widgets
import QtQuick
import Qt.labs.folderlistmodel
import qs.qml.core

// профіль: велика картка, ім'я з підписом і фото з мініатюр
Item {
    id: pg
    property var cfg
    signal changed(string key, var value)
    readonly property string home: Quickshell.env("HOME")
    readonly property string wallDir: cfg.wallpaperDir || Thumbs.walls       // та сама тека, що у виборі шпалер
    property string root: "walls"
    property string deep: ""                                                // тека всередині вибраної
    readonly property string full: (root === "walls" ? wallDir : home + root) + deep
    onRootChanged: deep = ""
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
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: line.modelData[1]; opacity: 0.55 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: field.forceActiveFocus() }
                TextInput {
                    font.family: Theme.face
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
        Segment { x: 62; cfg: pg.cfg; value: pg.root; onPicked: d => { pg.root = d; pg.deep = "" } model: [[L.t("Шпалери"), "walls"], [L.t("Зображення"), "/Pictures"], [L.t("Завантажене"), "/Downloads"], [L.t("Знімки"), "/Pictures/Screenshots"]] }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Btn { cfg: pg.cfg; visible: pg.deep !== ""; icon: "prev"; label: pg.deep.split("/").pop(); onClicked: pg.deep = pg.deep.replace(/\/[^\/]*$/, "") }
            T { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: Thumbs.left > 0 ? L.t("ще ") + Thumbs.left : photos.count ? L.t("Разом: ") + photos.count : ""; opacity: 0.55 }
            Btn { cfg: pg.cfg; visible: pg.cfg.avatar !== ""; label: L.t("Без фото"); onClicked: pg.changed("avatar", "") }
        }
    }
    Pics { id: photos; dir: pg.full; showDirs: true; showDirsFirst: true; sortField: FolderListModel.Time }
    T { anchors.horizontalCenter: parent.horizontalCenter; y: 420; visible: photos.count === 0; text: L.t("Тут картинок немає. Вибери іншу теку."); opacity: 0.6 }
    GridView {
        x: -4; y: 322; width: 816; height: parent.height - y; clip: true; cellWidth: 102; cellHeight: 102; cacheBuffer: 300
        model: photos; boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: ava
            required property string filePath
            required property string fileName
            required property bool fileIsDir
            required property int index
            readonly property bool chosen: pg.cfg.avatar === filePath
            width: 102; height: 102
            transform: Appear { from: 26; delay: (ava.index % 24) * 14; key: pg.visible }
            ClippingRectangle {
                anchors.centerIn: parent; width: 88; height: 88; radius: 44; color: "transparent"
                scale: am.pressed ? 0.9 : am.containsMouse || ava.chosen ? 1.06 : 1
                Behavior on scale { NumberAnimation { duration: 250 * Load.k; easing.type: Load.back } }
                Thumb { visible: !ava.fileIsDir; anchors.fill: parent; path: ava.fileIsDir ? "" : ava.filePath }
                Rectangle { visible: ava.fileIsDir; anchors.fill: parent; color: Qt.alpha(pg.cfg.color1, 0.18)
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 20; width: 26; height: 26; name: "folder"; tint: pg.cfg.color1 }
                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 50; width: 70; horizontalAlignment: Text.AlignHCenter; text: ava.fileName; font.pixelSize: 10 } }
                Rectangle { anchors.fill: parent; radius: 44; color: "transparent"; border { width: ava.chosen ? 4 : am.containsMouse ? 2 : 0; color: ava.chosen ? pg.cfg.color1 : "#80ffffff" } }
            }
            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); pg.changed("avatar", ava.filePath) } }
        }
    }
}
