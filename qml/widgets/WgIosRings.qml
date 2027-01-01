import QtQuick
import qs.qml.core

// кільця активності, тільки активність тут у комп'ютера
Ios {
    id: v
    tint: Theme.light ? null : ["#000000", "#000000"]
    readonly property var three: [["cpu", "red"], ["gpu", "green"], ["ram", "cyan"]]
    component Ring: WgRing { property string key; property string paint; tint: v.tone(paint); track: Qt.alpha(tint, 0.2); value: v.h.value(key); calm: 0.01; live: v.live }
    component Nest: Item { width: 138; height: 138
        Repeater { model: v.visible && (v.look === "small" || v.look === "medium") ? v.three : []; Ring { required property var modelData; required property int index; anchors.fill: parent; inset: index * 18; thick: 16; key: modelData[0]; paint: modelData[1]; opacity: v.real ? 1 : 1 - index * 0.22 } } }
    Nest { visible: v.look === "small" || v.look === "medium"; x: 16; y: 16 }
    Column { visible: v.look === "medium"; x: 178; anchors.verticalCenter: parent.verticalCenter; spacing: 6
        Repeater { model: v.look === "medium" ? v.three : []; Column { id: c; required property var modelData; width: 166
            T { width: 166; color: v.soft(0.8); text: WidgetKit.type(c.modelData[0]).name; font { pixelSize: 12; weight: 600 } }
            T { color: v.tone(c.modelData[1]); text: v.h.label(c.modelData[0]); font { pixelSize: 20; weight: 700 } } } } }
}
