import Quickshell.Widgets
import QtQuick
import qs.qml.core

// нотатка: жовта смуга й текст
Ios {
    id: v
    ClippingRectangle { anchors.fill: parent; radius: v.round; color: "transparent"
        Rectangle { width: parent.width; height: 42; color: v.glass ? "#33ffffff" : v.tone("yellow")
            readonly property color pen: v.glass ? "#ffffff" : v.real ? "#1c1c1e" : Theme.bg
            id: top
            Icon { x: 18; y: 13; width: 17; height: 17; name: "pen"; tint: top.pen }
            T { x: 42; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 58; color: top.pen; text: L.t("Нотатки"); font { pixelSize: 13; weight: 700 } } }
        T { x: 18; y: 52; width: parent.width - 36; height: 102; color: v.d?.text ? v.ink : v.soft(0.5); text: v.d?.text || L.t("Вибери мене в редакторі й напиши щось"); wrapMode: Text.Wrap; fontSizeMode: Text.Fit; minimumPixelSize: 11; font { pixelSize: v.look === "small" ? 15 : 18; weight: 500 } } }
}
