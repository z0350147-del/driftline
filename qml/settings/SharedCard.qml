import QtQuick
import qs.qml.core

// присет зі спільноти, який уже тут: клац ставить його, хрестик прибирає
Rectangle {
    id: c
    property var live              // щойно прибраний зникає разом із карткою, тому показуємо останній відомий
    property var look: live
    onLiveChanged: if (live) look = live
    property var page
    readonly property bool on: !!look && page.worn(look)
    readonly property bool wait: Shared.busy === "wall" && Shared.wanted?.id === look.id
    width: 260; height: 212; radius: 20
    color: Theme.fade(hit.containsMouse ? 0.1 : 0.055); Behavior on color { ColorAnimation { duration: 160 * Load.k } }
    border { width: on ? 2 : 0; color: page.cfg.color1 }
    scale: hit.pressed ? 0.97 : 1; Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Easing.OutCubic } }
    NumberAnimation on opacity { from: 0; to: 1; duration: 220 }
    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); c.page.put(c.look) } }
    LookMini { x: 8; y: 8; width: 244; height: 137; radius: 14; look: c.look }
    T { x: 16; y: 156; width: 228; elide: Text.ElideRight; font.bold: true; text: c.look.name }
    T { x: 16; y: 179; width: 228; elide: Text.ElideRight; font.pixelSize: 12; opacity: 0.65; text: c.wait ? L.t("Завантажую…") : c.on ? L.t("Зараз на столі") : c.look.by ? L.t("від ") + c.look.by : L.t("без імені") }
    Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 16; y: 16; width: 30; height: 30; radius: 15; color: Qt.alpha(Theme.bg, del.containsMouse ? 1 : 0.8)
        opacity: hit.containsMouse || del.containsMouse ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 * Load.k } }
        T { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12 }
        MouseArea { id: del; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); Shared.drop(c.look.id) } }
    }
}
