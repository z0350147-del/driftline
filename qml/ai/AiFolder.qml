import Quickshell
import QtQuick
import Qt.labs.folderlistmodel
import qs.qml.core

// яку теку показати ШІ
Rectangle {
    id: p
    property var cfg
    property string at: home
    property bool dots: false
    property int corner: 0
    readonly property string home: Quickshell.env("HOME")
    // те, що вище за дім, не віддаємо
    readonly property bool wide: at === "/" || home.startsWith(at + "/")
    signal leave()
    signal picked(string dir)
    function show(dir) { at = dir || home; dots = at.indexOf("/.") >= 0; visible = true }
    function into(d) { at = d; list.contentY = 0 }
    width: 638; height: 380; radius: 24; color: Theme.fade(0.055)
    MouseArea { anchors.fill: parent }
    T { x: 22; y: 20; text: L.t("Яку теку показати ШІ"); font { pixelSize: 18; bold: true } }
    Btn { anchors.right: parent.right; anchors.rightMargin: 16 + p.corner; y: 14; cfg: p.cfg; icon: "back"; label: L.t("До розмови"); onClicked: p.leave() }
    T { x: 22; y: 52; width: 594; wrapMode: Text.Wrap; elide: Text.ElideNone; opacity: 0.6
        text: L.t("У ній він читатиме без запитань, прочитане йде до ") + (Ai.by === "ollama" ? "Ollama" : Ai.who[Ai.by]?.name ?? "") + L.t(". Про зміни, інші теки й файли з ключами чи паролями спершу спитає.") }
    Row {
        x: 20; y: 94; spacing: 8
        Btn { id: up; cfg: p.cfg; icon: "back"; onClicked: if (p.at !== "/") p.into(p.at.replace(/\/[^/]*$/, "") || "/") }
        Btn { id: hb; cfg: p.cfg; label: L.t("Дім"); on: p.at === p.home; onClicked: p.into(p.home) }
        Btn { id: cb; cfg: p.cfg; label: ".config"; on: p.at === p.home + "/.config"; onClicked: { p.dots = true; p.into(p.home + "/.config") } }
        Btn { id: db; cfg: p.cfg; label: L.t("Приховані"); on: p.dots; onClicked: p.dots = !p.dots }
        T { anchors.verticalCenter: parent.verticalCenter; width: 598 - up.width - hb.width - cb.width - db.width - 32; text: Ai.near(p.at); elide: Text.ElideMiddle; opacity: 0.7 }
    }
    FolderListModel { id: dirs; folder: "file://" + encodeURI(p.at).replace(/#/g, "%23").replace(/\?/g, "%3F"); showFiles: false; showDirs: true; showHidden: p.dots; showDotAndDotDot: false; caseSensitive: false }
    GridView {
        id: list
        x: 20; y: 138; width: 600; height: 180; clip: true; cellWidth: 200; cellHeight: 42; boundsBehavior: Flickable.StopAtBounds
        model: dirs
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => list.contentY = Math.max(0, Math.min(Math.max(0, list.contentHeight - list.height), list.contentY - e.angleDelta.y * 0.7)) }
        delegate: Item {
            id: d
            required property string fileName
            required property string filePath
            width: 200; height: 42
            Rectangle {
                width: 194; height: 36; radius: 14; color: dm.containsMouse ? Theme.fade(0.13) : Theme.fade(0.06); Behavior on color { ColorAnimation { duration: 140 } }
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "folder"; tint: p.cfg.color1 }
                T { x: 36; width: 148; anchors.verticalCenter: parent.verticalCenter; text: d.fileName }
                MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.into(d.filePath) } }
            }
        }
    }
    T { visible: dirs.status === FolderListModel.Ready && dirs.count === 0; x: 22; y: 146; text: L.t("Далі тек немає"); opacity: 0.5 }
    T { visible: p.wide; x: 22; y: 340; width: 400; text: L.t("Зайди в якусь теку"); opacity: 0.6 }
    Btn { visible: !p.wide; anchors.right: parent.right; anchors.rightMargin: 16; y: 332; cfg: p.cfg; on: true; icon: "check"; label: L.t("Дати цю теку"); onClicked: p.picked(p.at) }
}
