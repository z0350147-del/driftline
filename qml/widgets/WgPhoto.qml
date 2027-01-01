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
    readonly property bool own: /^(~\/|\/)/.test((d?.text ?? "").trim())
    property int shift: 0
    component Pic: WgPic { cfg: v.cfg; s: v.s; text: v.d?.text ?? ""; shift: v.shift }
    ClippingRectangle { visible: v.look === "frame"; anchors.fill: parent; anchors.margins: 8; radius: Math.max(14, Math.min(26, v.cfg.cardRadius)); color: "transparent"; Pic { anchors.fill: parent } }
    ClippingRectangle { visible: v.look === "circle"; anchors.fill: parent; anchors.margins: 8; radius: width / 2; color: "transparent"; Pic { anchors.fill: parent } }
    // повертаємо готову картинку з прозорим краєм: інакше край фото зубчастий
    Item {
        visible: v.look === "polaroid"; anchors.fill: parent; anchors.margins: 12; rotation: -3; layer.enabled: visible; layer.smooth: true
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 6; color: "#f5f2ec" }
        Item { x: 12; y: 12; width: parent.width - 24; height: parent.height - 56; clip: true; Pic { anchors.fill: parent } }
        T { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 15; color: "#3a3630"; text: v.uk.toString(v.s.now, "d MMMM"); font { pixelSize: 14; italic: true } }
    }
    MouseArea { anchors.fill: parent; enabled: !v.own; onClicked: v.shift++ }
}
