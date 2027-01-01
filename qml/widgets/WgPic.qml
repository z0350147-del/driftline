import Quickshell
import QtQuick
import qs.qml.core

// своя картинка або щогодини інша зі шпалер
Item {
    id: p
    property var cfg
    property var s
    property string text            // шлях, який вписали в редакторі
    property int shift: 0
    readonly property string own: { const t = text.trim(); return t.startsWith("~/") ? Quickshell.env("HOME") + t.slice(1) : t.startsWith("/") ? t : "" }
    Pics { id: files; dir: p.own ? "" : p.cfg.wallpaperDir || Thumbs.walls }
    readonly property int at: files.count ? (s.now.getDate() * 24 + s.now.getHours() + shift) % files.count : -1
    readonly property string path: own ? "" : at >= 0 ? files.get(at, "filePath") ?? "" : ""
    Image { anchors.fill: parent; visible: p.own !== ""; autoTransform: true; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 700; source: p.own ? "file://" + encodeURI(p.own).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
    Thumb { anchors.fill: parent; visible: !p.own; path: p.path }
}
