import QtQuick
import Quickshell.Widgets
import qs.qml.core

// музика: скляна картка, крізь неї видно шпалеру
Ios {
    id: v
    clear: true
    readonly property var p: s.player
    readonly property bool on: !!p?.isPlaying
    readonly property string art: p?.trackArtUrl ?? ""
    readonly property color pen: ink
    readonly property string title: Song.title(p) || L.t("Музика")
    readonly property string who: Song.artist(p) || (Song.title(p) ? "" : L.t("Нічого не грає"))
    Timer { interval: 1000; repeat: true; running: v.live && v.visible && v.on && v.look === "medium"; onTriggered: v.p.positionChanged() }
    component Art: ClippingRectangle {
        color: v.soft(0.12)
        Icon { anchors.centerIn: parent; width: parent.width * 0.4; height: width; name: "note"; tint: v.tone("pink") }
        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 720; mipmap: true; source: v.art } }
    component Key: Item {
        id: k
        property string icon
        signal clicked()
        width: 44; height: 40
        Icon { anchors.centerIn: parent; width: 24; height: 24; solid: true; name: k.icon; tint: v.pen; scale: km.pressed ? 0.8 : km.containsMouse ? 1.15 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } } }
        MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.clicked() } }
    Item { visible: v.look === "small"; anchors.fill: parent; anchors.margins: 16
        Art { width: 74; height: 74; radius: 12 }
        Icon { anchors.right: parent.right; width: 20; height: 20; name: "note"; tint: v.tone("pink") }
        T { y: 84; width: parent.width; color: v.pen; maximumLineCount: 1; text: v.title; font { pixelSize: 13; weight: 700 } }
        T { y: 101; width: parent.width; color: Qt.alpha(v.pen, 0.65); maximumLineCount: 1; text: v.who; font.pixelSize: 12 }
        T { y: 121; width: parent.width; color: v.tone("pink"); text: v.on ? L.t("Зараз грає") : L.t("Пауза"); visible: !!Song.title(v.p); font { pixelSize: 11; weight: 700 } }
        MouseArea { anchors.fill: parent; enabled: !!v.p; cursorShape: Qt.PointingHandCursor; onClicked: v.p.togglePlaying() } }
    Item { visible: v.look === "medium"; anchors.fill: parent; anchors.margins: 16
        Art { width: 138; height: 138; radius: 18 }
        T { x: 154; y: 8; width: 174; color: v.pen; maximumLineCount: 1; text: v.title; font { pixelSize: 16; weight: 700 } }
        T { x: 154; y: 31; width: 174; color: Qt.alpha(v.pen, 0.65); maximumLineCount: 1; text: v.who; font.pixelSize: 13 }
        Rectangle { x: 154; y: 66; width: 172; height: 5; radius: 2.5; color: Qt.alpha(v.pen, 0.22)
            Rectangle { height: 5; radius: 2.5; color: v.pen; visible: width > 0; width: v.p && v.p.length > 0 ? parent.width * Math.max(0, Math.min(1, v.p.position / v.p.length)) : 0 } }
        Row { x: 166; y: 88; spacing: 8
            Key { icon: "prev"; onClicked: v.p?.previous() }
            Key { icon: v.on ? "pause" : "play"; onClicked: v.p?.togglePlaying() }
            Key { icon: "next"; onClicked: v.p?.next() } } }
}
