import QtQuick
import qs.qml.core

// автотема: денна й вечірня; яку саме, вибирають клацом по темі нижче
Rectangle {
    id: a
    property var cfg
    signal switched(bool on)
    readonly property bool on: cfg.autoTheme === true
    readonly property var sun: (cfg.sun || "07:00-20:00").split("-")
    width: 808; height: 92; radius: 24; color: Theme.fade(m.containsMouse ? 0.1 : 0.055)
    border { width: on ? 2 : 0; color: cfg.color1 }
    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.play(a.on ? "off" : "on"); a.switched(!a.on) } }
    Icon { x: 22; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; name: "half"; tint: a.on ? a.cfg.color1 : Theme.text }
    T { x: 66; y: 24; text: L.t("Тема за часом доби"); font { pixelSize: 15; bold: true } }
    T { x: 66; y: 48; width: 300; font.pixelSize: 12; opacity: 0.6; text: a.on ? L.t("Клацни світлу або темну тему, щоб замінити") : L.t("Вдень світла, увечері темна") }
    Row {
        anchors { right: parent.right; rightMargin: 92; verticalCenter: parent.verticalCenter } spacing: 10
        opacity: a.on ? 1 : 0.45; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } }
        Repeater {
            model: [[a.cfg.themeDay, a.sun[0], "sun"], [a.cfg.themeNight, a.sun[1], "moon"]]
            Rectangle {
                id: sw
                required property var modelData
                required property int index
                readonly property bool wall: modelData[0] === "matugen"
                readonly property var t: String(modelData[0]).split("|")
                readonly property color ink: wall ? index ? "#ffffff" : "#1a1a1a" : "#" + (t[2] ?? "ffffff")
                width: 156; height: 60; radius: 18; color: wall ? index ? "#141414" : "#f2f2f2" : "#" + (t[1] ?? "141414")
                border { width: 1; color: Theme.fade(0.16) }
                Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: sw.modelData[2]; tint: sw.wall ? a.cfg.color1 : "#" + (sw.t[3] ?? "ffffff") }
                T { x: 44; y: 12; width: 104; color: sw.ink; font { pixelSize: 13; bold: true } text: sw.wall ? L.t("Зі шпалери") : sw.t[0] }
                T { x: 44; y: 32; color: sw.ink; opacity: 0.6; font.pixelSize: 11; text: L.t("з ") + sw.modelData[1] }
            }
        }
    }
    Rectangle {
        anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
        width: 54; height: 32; radius: 16; color: a.on ? a.cfg.color1 : Theme.fade(0.16); Behavior on color { ColorAnimation { duration: 220 * Load.k } }
        Rectangle { y: 4; x: a.on ? 26 : 4; width: 24; height: 24; radius: 12; color: a.on ? Theme.bg : Theme.text; Behavior on x { NumberAnimation { duration: 280 * Load.k; easing.type: Load.back } } }
    }
}
