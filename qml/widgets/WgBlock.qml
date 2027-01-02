import QtQuick
import Quickshell.Widgets
import qs.qml.core

// плеєр у стилі «Фігур»: суцільний блок, обкладинка аркою
Rectangle {
    id: v
    property var p
    property color accent
    property bool on
    property string title
    property string who
    readonly property real hue: Math.max(0, accent.hslHue)
    readonly property color deep: Qt.hsla(hue, Math.min(0.4, accent.hslSaturation), 0.17, 1)
    radius: 46; color: Qt.hsla(hue, Math.min(0.85, accent.hslSaturation), 0.76, 1)
    ClippingRectangle {
        x: 18; y: 18; width: 124; height: 144; topLeftRadius: 62; topRightRadius: 62; bottomLeftRadius: 30; bottomRightRadius: 30; color: v.deep
        Icon { anchors.centerIn: parent; width: 42; height: 42; name: "note"; tint: v.color }
        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true; source: v.p?.trackArtUrl ?? "" }
    }
    T { x: 162; y: 28; width: 236; text: v.title; color: v.deep; maximumLineCount: 1; font { family: Theme.display; pixelSize: 18; weight: 800 } }
    T { x: 162; y: 56; width: 236; text: v.who; color: v.deep; opacity: 0.75; maximumLineCount: 1; font.pixelSize: 14 }
    component Act: Rectangle {
        id: a
        property string icon
        property bool strong: false
        signal clicked()
        height: 60; radius: strong ? 22 : 30; color: strong ? v.deep : Qt.alpha(v.deep, am.containsMouse ? 0.26 : 0.16)
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        scale: am.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
        Icon { anchors.centerIn: parent; width: 22; height: 22; name: a.icon; tint: a.strong ? v.color : v.deep }
        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: a.clicked() }
    }
    Row { x: 162; y: 100; spacing: 8
        Act { width: 60; icon: "prev"; onClicked: v.p?.previous() }
        Act { width: 100; strong: true; icon: v.on ? "pause" : "play"; onClicked: v.p?.togglePlaying() }
        Act { width: 60; icon: "next"; onClicked: v.p?.next() } }
}
