import QtQuick
import Quickshell.Services.UPower
import qs.qml.core

// заряд: чотири кільця. Без пристроїв із батареєю показує навантаження комп'ютера
Ios {
    id: v
    function icon(b) { const t = b.type; return t === UPowerDeviceType.Mouse ? "mouse" : t === UPowerDeviceType.Keyboard ? "keys" : t === UPowerDeviceType.Headset || t === UPowerDeviceType.Headphones ? "head" : t === UPowerDeviceType.Phone ? "phone" : "battery" }
    readonly property var devs: look.startsWith("pc") ? [] : UPower.devices.values.filter(b => b.percentage > 0 && (b.isLaptopBattery || b.model)).slice(0, 4).map(b => ({ icon: icon(b), v: b.percentage, text: Math.round(b.percentage * 100) + "%", paint: b.percentage <= 0.2 ? "red" : "green" }))
    readonly property bool pc: look.startsWith("pc")
    readonly property bool wide: look === "medium" || look === "pcwide"
    readonly property var list: {
        const l = pc ? [["bolt", "cpu", "green"], ["video", "gpu", "cyan"], ["apps", "ram", "orange"], ["drive", "disk", "blue"]].map(o => ({ icon: o[0], v: h.value(o[1]), text: h.label(o[1]), paint: h.value(o[1]) > 0.9 ? "red" : o[2] })) : devs.slice()
        while (l.length < 4) l.push(null)
        return l
    }
    component Cell: Item {
        id: c
        required property int index
        readonly property var o: v.list[index]
        width: v.wide ? 70 : 62; height: v.wide ? 104 : 62
        WgRing { id: r; width: parent.width; height: width; thick: 6.5; tint: v.tone(c.o?.paint ?? "green"); track: v.soft(0.12); value: c.o?.v ?? 0; calm: 0.01; live: v.live }
        Icon { anchors.centerIn: r; anchors.verticalCenterOffset: v.wide ? 0 : -6; width: v.wide ? 26 : 19; height: width; name: c.o?.icon ?? "battery"; tint: v.ink; opacity: c.o ? 1 : 0.2 }
        T { visible: !!c.o; anchors.horizontalCenter: parent.horizontalCenter; y: v.wide ? 78 : 35; color: v.ink; text: c.o?.text ?? ""; font { pixelSize: v.wide ? 17 : 11; weight: 600 } } }
    Grid { anchors.centerIn: parent; anchors.verticalCenterOffset: !v.wide ? 0 : v.pc || v.devs.length ? 4 : 0; columns: v.wide ? 4 : 2; spacing: v.wide ? 14 : 12; Repeater { model: 4; Cell {} } }
    T { visible: !v.pc && !v.devs.length && v.wide; anchors.horizontalCenter: parent.horizontalCenter; y: 128; width: 320; horizontalAlignment: Text.AlignHCenter; color: v.soft(0.5); text: L.t("Пристроїв із батареєю не видно"); font.pixelSize: 11 }
}
