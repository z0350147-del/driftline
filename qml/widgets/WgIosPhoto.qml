import Quickshell.Widgets
import QtQuick
import qs.qml.core

// фото на всю картку з датою внизу
Ios {
    id: v
    ClippingRectangle { anchors.fill: parent; radius: v.round; color: "transparent"
        WgPic { id: pic; anchors.fill: parent; cfg: v.cfg; s: v.s; text: v.d?.text ?? "" }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.min(parent.height, 110); gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: 1; color: "#a6000000" } } }
        T { x: 18; width: parent.width - 36; anchors.bottom: dt.top; color: "#ffffff"; text: L.t("Фото дня"); font { pixelSize: 11; weight: 700 } opacity: 0.8 }
        T { id: dt; x: 18; width: parent.width - 36; anchors.bottom: parent.bottom; anchors.bottomMargin: 15; color: "#ffffff"; text: L.loc.toString(v.s.now, "d MMMM"); font { pixelSize: v.look === "small" ? 15 : 19; weight: 700 } } }
    MouseArea { anchors.fill: parent; enabled: !pic.own; onClicked: pic.shift++ }
}
