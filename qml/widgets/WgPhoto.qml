import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// картинка в рамці
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property string own: { const t = (d?.text ?? "").trim(); return t.startsWith("~/") ? Quickshell.env("HOME") + t.slice(1) : t.startsWith("/") ? t : "" }
    property int shift: 0
    // своя картинка або щогодини інша зі шпалер
    Pics { id: files; dir: v.own ? "" : v.cfg.wallpaperDir || Thumbs.walls }
    readonly property int at: files.count ? (s.now.getDate() * 24 + s.now.getHours() + shift) % files.count : -1
    readonly property string path: own || (at >= 0 ? files.get(at, "filePath") ?? "" : "")
    component Pic: Item {
        Image { anchors.fill: parent; visible: v.own !== ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 700; source: v.own ? "file://" + encodeURI(v.own).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
        Thumb { anchors.fill: parent; visible: !v.own; path: v.own ? "" : v.path }
    }
    ClippingRectangle { visible: v.look === "frame"; anchors.fill: parent; anchors.margins: 8; radius: Math.max(14, Math.min(26, v.cfg.cardRadius)); color: "transparent"; Pic { anchors.fill: parent } }
    ClippingRectangle { visible: v.look === "circle"; anchors.fill: parent; anchors.margins: 8; radius: width / 2; color: "transparent"; Pic { anchors.fill: parent } }
    Rectangle {
        visible: v.look === "polaroid"; anchors.fill: parent; anchors.margins: 14; radius: 6; color: "#f5f2ec"; rotation: -3; antialiasing: true
        Item { x: 10; y: 10; width: parent.width - 20; height: parent.height - 52; clip: true; Pic { anchors.fill: parent } }
        T { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 13; color: "#3a3630"; text: v.uk.toString(v.s.now, "d MMMM"); font { pixelSize: 14; italic: true } }
    }
    MouseArea { anchors.fill: parent; enabled: !v.own; onClicked: v.shift++ }
}
