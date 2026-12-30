import Quickshell
import Quickshell.Widgets
import QtQuick
import Quickshell.Services.UPower
import qs.qml.core

// заряд миші, навушників, ноутбука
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
    readonly property var devs: UPower.devices.values.filter(b => b.percentage > 0 && (b.isLaptopBattery || b.model)).slice(0, 3)
    readonly property var one: devs[0] ?? null
    function name(b) { return b.isLaptopBattery ? L.t("Батарея") : b.model }
    function tint(b) { return b.percentage <= 0.2 ? "#ff6b61" : v.accent }
    Item {
        visible: v.look === "list"; anchors.fill: parent
        T { anchors.centerIn: parent; width: 250; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; visible: !v.devs.length; text: L.t("Пристроїв із батареєю не видно"); opacity: 0.55 }
        Column { x: 22; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Repeater { model: v.devs; Item {
                id: r
                required property var modelData
                width: 256; height: 38
                T { width: 190; text: v.name(r.modelData); font.bold: true }
                T { anchors.right: parent.right; text: Math.round(r.modelData.percentage * 100) + "%"; color: v.tint(r.modelData); font.bold: true }
                WgBar { y: 24; width: 256; height: 8; tint: v.tint(r.modelData); value: r.modelData.percentage; live: v.live }
            } } }
    }
    Item {
        visible: v.look === "ring"; anchors.fill: parent
        WgRing { anchors.fill: parent; inset: 12; tint: v.one ? v.tint(v.one) : v.accent; value: v.one?.percentage ?? 0 }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 40; width: 24; height: 24; name: "bolt" }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 68; text: v.one ? Math.round(v.one.percentage * 100) + "%" : "—"; font { pixelSize: 26; bold: true } }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 104; width: 104; horizontalAlignment: Text.AlignHCenter; text: v.one ? v.name(v.one) : L.t("Немає"); opacity: 0.6; font.pixelSize: 11 }
    }
}
