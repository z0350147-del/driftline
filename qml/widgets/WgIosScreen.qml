import QtQuick
import qs.qml.core

// екранний час за сьогодні
Ios {
    id: v
    readonly property var lead: h.apps.slice(0, look === "small" ? 3 : 4)
    readonly property var paints: ["blue", "cyan", "orange", "green"]
    Item { anchors.fill: parent; anchors.margins: 18
        T { width: v.look === "small" ? parent.width : 124; color: v.soft(0.6); text: L.t("Сьогодні"); font { pixelSize: 12; weight: 700 } }
        T { y: 15; width: v.look === "small" ? parent.width : 124; color: v.ink; text: v.h.span(v.h.total); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; font { pixelSize: 25; weight: 600 } }
        T { visible: !v.lead.length; x: v.look === "small" ? 0 : 140; y: v.look === "small" ? 60 : 0; width: v.look === "small" ? parent.width : 184; height: v.look === "small" ? 70 : parent.height; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; color: v.soft(0.5); text: L.t("Тут з’являться програми, якими ти користуєшся"); font.pixelSize: 12 }
        // одна смужка з кольорових частин
        Row { id: strip; visible: v.look === "small" && v.lead.length > 0; y: 56; width: parent.width; spacing: 2
            Repeater { model: strip.visible ? v.lead : []; Rectangle { required property var modelData; required property int index; height: 9; radius: 3; width: Math.max(4, (strip.width - 4) * modelData[1] / Math.max(1, v.h.total)); color: v.tone(v.paints[index]); opacity: v.real ? 1 : 1 - index * 0.25 } } }
        Column { visible: v.look === "small"; y: 76; width: parent.width; spacing: 2; Repeater { model: v.look === "small" ? v.lead : []
            Item { id: a; required property var modelData; required property int index; width: parent.width; height: 18
                Rectangle { y: 5; width: 8; height: 8; radius: 4; color: v.tone(v.paints[a.index]); opacity: v.real ? 1 : 1 - a.index * 0.25 }
                T { x: 14; width: parent.width - 14; color: v.ink; maximumLineCount: 1; text: v.h.appName(a.modelData[0]); font { pixelSize: 12; weight: 600 } } } } }
        Column { visible: v.look === "medium"; x: 140; width: 184; spacing: 5; Repeater { model: v.look === "medium" ? v.lead : []
            Item { id: b; required property var modelData; required property int index; width: 184; height: 30
                T { width: 120; color: v.ink; maximumLineCount: 1; text: v.h.appName(b.modelData[0]); font { pixelSize: 12; weight: 600 } }
                T { anchors.right: parent.right; color: v.soft(0.55); text: v.h.span(b.modelData[1]); font.pixelSize: 11 }
                Rectangle { y: 20; width: 184; height: 6; radius: 3; color: v.soft(0.1)
                    Rectangle { height: 6; radius: 3; color: v.tone(v.paints[b.index]); width: Math.max(6, 184 * b.modelData[1] / Math.max(1, v.lead[0][1])) } } } } } }
}
