import QtQuick
import qs.qml.core
import qs.qml.settings

// острівець під стрічкою: назва, перехід, кольори, випадкова, поставити
Rectangle {
    id: bar
    property var deck
    readonly property var cfg: deck.cfg
    readonly property var kinds: SettingsKit.fx
    readonly property int at: Math.max(0, kinds.findIndex(f => f[1] === cfg.wallAnim))
    function turn(n) {
        if (deck.leaving) return
        way = n
        deck.changed("wallAnim", kinds[(at + n + kinds.length) % kinds.length][1])
        deck.tryOut()
    }
    property int way: 1
    width: line.width + 35; height: 56; radius: 28; color: Theme.alt("#000000", Theme.bg)
    // кліки повз кнопки не закривають вікно
    MouseArea { anchors.fill: parent; onWheel: e => e.accepted = true }

    // напис, що змінюючись, виїжджає з того боку, куди рухались
    component Roll: Item {
        id: roll
        property string value
        property int way: 1
        property bool side: true
        property alias ink: txt.color
        property alias bold: txt.font.bold
        property alias align: txt.horizontalAlignment
        height: 20; clip: true
        onValueChanged: go.restart()
        T { id: txt; width: parent.width; height: 20; verticalAlignment: Text.AlignVCenter; text: roll.value; font.pixelSize: 14; transform: Translate { id: tr } }
        ParallelAnimation {
            id: go
            NumberAnimation { target: tr; property: roll.side ? "x" : "y"; from: roll.way * 18; to: 0; duration: 240; easing.type: Easing.OutCubic }
            NumberAnimation { target: txt; property: "opacity"; from: 0; to: 1; duration: 200 }
        }
    }
    component Arrow: Item {
        id: ar
        property bool prev: false
        signal clicked()
        width: 34; height: 40; anchors.verticalCenter: parent.verticalCenter
        Icon { anchors.centerIn: parent; width: 16; height: 16; name: ar.prev ? "back" : "arrow"; tint: am.containsMouse ? bar.cfg.color1 : Theme.fade(0.7); scale: am.pressed ? 0.8 : 1; Behavior on scale { NumberAnimation { duration: 160 * Load.k; easing.type: Load.back } } }
        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); ar.clicked() } }
    }
    component Line: Rectangle { width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: Theme.fade(0.16) }

    Row {
        id: line
        x: 24; height: parent.height; spacing: 14
        Roll { width: 230; anchors.verticalCenter: parent.verticalCenter; value: bar.deck.title; way: bar.deck.dir; bold: true }
        T {
            anchors.verticalCenter: parent.verticalCenter; width: 62; horizontalAlignment: Text.AlignRight; opacity: 0.55; font.features: { "tnum": 1 }
            text: (bar.deck.count ? bar.deck.real(bar.deck.target) + 1 : 0) + " / " + bar.deck.count
        }
        Btn { anchors.verticalCenter: parent.verticalCenter; cfg: bar.cfg; icon: "heart"; on: Favs.has(bar.deck.focus1); onClicked: bar.deck.love() }
        Line {}
        Row {
            height: parent.height
            Arrow { prev: true; onClicked: bar.turn(-1) }
            Roll { width: 116; anchors.verticalCenter: parent.verticalCenter; value: bar.kinds[bar.at][0]; way: bar.way; side: false; align: Text.AlignHCenter }
            Arrow { onClicked: bar.turn(1) }
        }
        Line {}
        Btn {
            anchors.verticalCenter: parent.verticalCenter; cfg: bar.cfg; icon: "palette"; label: bar.cfg.matugen ? L.t("Кольори: зі шпалери") : L.t("Кольори: свої"); on: bar.cfg.matugen
            onClicked: { const v = !bar.cfg.matugen; bar.deck.tinted = v; bar.deck.changed("matugen", v) }
        }
        Btn { anchors.verticalCenter: parent.verticalCenter; cfg: bar.cfg; icon: "dice"; label: L.t("Випадкова"); onClicked: bar.deck.lucky() }
        Btn { anchors.verticalCenter: parent.verticalCenter; cfg: bar.cfg; icon: "folder"; onClicked: { bar.deck.closed(); bar.deck.changed("_wallFolder", true) } }
        Btn { anchors.verticalCenter: parent.verticalCenter; cfg: bar.cfg; icon: "check"; label: L.t("Поставити"); on: true; onClicked: bar.deck.apply() }
    }
}
