import QtQuick
import Quickshell.Widgets
import qs.qml.core
import qs.qml.widgets

// картка готового вигляду: шпалера, а на ній готова картинка віджетів
Rectangle {
    id: t
    property var cfg
    property var set
    property bool lock: false
    property bool sel: false
    property int index: 0
    signal picked()
    readonly property real shotWidth: width - 16
    readonly property string shot: { const f = Shots.file(set, lock, Shots.era(cfg)); return Shots.have[f] ? f : Shots.last[Shots.id(set, lock) + cfg.lang] ?? "" }
    width: 262; height: shotWidth * 9 / 16 + 62; radius: 24; color: Theme.fade(m.containsMouse ? 0.12 : 0.055); border { width: sel ? 2 : 0; color: cfg.color1 }
    Behavior on color { ColorAnimation { duration: 160 * Load.k } }
    transform: Appear { delay: Math.min(t.index, 8) * 35; from: 24 }
    scale: m.pressed ? 0.97 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
    ClippingRectangle {
        x: 8; y: 8; width: t.shotWidth; height: t.shotWidth * 9 / 16; radius: 17; color: "#0d0b14"
        Thumb { anchors.fill: parent; path: (t.lock && t.cfg.lockWall) || t.cfg.wallpaper }
        Rectangle { anchors.fill: parent; color: "#0d0b14"; opacity: t.lock ? 0.45 : 0.1 }
        Image { anchors.fill: parent; asynchronous: true; mipmap: true; source: t.shot ? "file://" + encodeURI(Shots.dir + "/" + t.shot) : ""; onStatusChanged: if (status === Image.Error) { const f = t.shot; Qt.callLater(() => Shots.lost(f)) } opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 * Load.k } } }
    }
    T { x: 14; y: t.height - 48; width: t.width - (t.sel ? 50 : 28); elide: Text.ElideRight; text: t.set.name; font { pixelSize: 14; bold: true } }
    T { x: 14; y: t.height - 27; width: t.width - 28; elide: Text.ElideRight; text: t.set.sub; opacity: 0.6; font.pixelSize: 11 }
    Rectangle { visible: t.sel; x: t.width - 34; y: t.height - 50; width: 22; height: 22; radius: 11; color: t.cfg.color1; Icon { anchors.centerIn: parent; width: 14; height: 14; name: "check"; tint: Theme.bg } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); t.picked() } }
}
