import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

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
    readonly property string nick: cfg.nick || (Quickshell.env("USER") ?? "")
    readonly property int hr: s.now.getHours()
    readonly property string hello: hr < 5 || hr >= 23 ? L.t("Доброї ночі") : hr < 12 ? L.t("Доброго ранку") : hr < 18 ? L.t("Добрий день") : L.t("Добрий вечір")
    component Face: Item {
        id: fc
        // без фото це просте коло: обрізання на дробовому масштабі рве край
        Rectangle { anchors.fill: parent; radius: width / 2; color: v.accent; visible: im.status !== Image.Ready
            T { anchors.centerIn: parent; text: v.nick.charAt(0).toUpperCase(); color: Theme.bg; font { pixelSize: fc.width * 0.45; bold: true } } }
        ClippingRectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; visible: im.status === Image.Ready
            Image { id: im; anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 800; mipmap: true; source: Thumbs.url(v.cfg.avatar) } }
        // орбіта навколо портрета
        Item { anchors.centerIn: parent; width: parent.width + 14; height: width
            RotationAnimation on rotation { from: 0; to: 360; duration: 7000; loops: Animation.Infinite; running: v.live && v.visible; paused: running && Load.heavy }
            Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 2; color: Qt.alpha(v.accent, 0.35) } }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -4; width: 10; height: 10; radius: 5; color: v.accent } }
    }
    Item { visible: v.look === "card"; anchors.fill: parent
        Face { x: 24; y: 23; width: 64; height: 64 }
        T { x: 112; y: 28; width: 172; text: v.nick; font { pixelSize: 21; bold: true } } T { x: 112; y: 60; width: 172; text: v.cfg.tag || L.t("Працює ") + v.h.uptime; opacity: 0.65; font.pixelSize: 12 } }
    Item { visible: v.look === "hello"; anchors.fill: parent
        T { x: 24; y: 20; width: 312; text: v.hello + ","; opacity: 0.7; font.pixelSize: 18 }
        T { x: 24; y: 44; width: 270; text: v.nick; color: v.accent; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; font { pixelSize: 38; bold: true } }
        T { anchors.right: parent.right; anchors.rightMargin: 24; y: 40; text: "👋"; font.pixelSize: 34; transformOrigin: Item.BottomRight
            SequentialAnimation on rotation { running: v.live && v.visible && v.look === "hello"; paused: running && Load.heavy; loops: Animation.Infinite; NumberAnimation { to: 18; duration: 160 } NumberAnimation { to: -10; duration: 220 } NumberAnimation { to: 16; duration: 200 } NumberAnimation { to: 0; duration: 200 } PauseAnimation { duration: 3500 } } } }
    Item { visible: v.look === "face"; anchors.fill: parent
        Face { anchors.horizontalCenter: parent.horizontalCenter; y: 26; width: 104; height: 104 }
        T { x: 10; y: 148; width: 150; horizontalAlignment: Text.AlignHCenter; text: v.nick; font { pixelSize: 19; bold: true } } T { x: 10; y: 174; width: 150; horizontalAlignment: Text.AlignHCenter; text: v.cfg.tag || v.hello; opacity: 0.65; font.pixelSize: 12 } }
}
