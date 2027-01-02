import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.qml.core

// живий острів для сторінок «Острів», «Анімації» та «Головне меню»; клац розгортає
ClippingRectangle {
    id: p
    property var cfg
    property int page: 2
    property bool big: page === 4
    readonly property real motion: cfg.animationMs + cfg.overshoot * 10000
    readonly property color skin: Theme.skin(cfg.islandColor, cfg.color1)
    property bool up: false
    Timer { interval: 300; running: true; onTriggered: p.up = true }
    onMotionChanged: if (up) replay.restart()
    onPageChanged: big = page === 4
    Timer { id: replay; interval: 350; onTriggered: p.big = !p.big }
    // на сторінці анімацій острів рухається сам
    Timer { interval: 1900; repeat: true; running: p.visible && p.page === 3; onTriggered: p.big = !p.big }
    radius: 24; color: "#141019"
    Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; source: Thumbs.url(p.cfg.wallpaper); opacity: 0.85 }
    MouseArea { anchors.fill: parent; onClicked: p.big = !p.big }
    component W: Text { color: Theme.alt("#ffffff", Theme.text); textFormat: Text.PlainText; font { pixelSize: 13; bold: true } }
    Rectangle {
        x: 12 + (parent.width - width - 24) * at; y: 12; clip: true
        property real at: p.cfg.islandPos === "left" ? 0 : p.cfg.islandPos === "right" ? 1 : 0.5
        Behavior on at { NumberAnimation { duration: 500 * Load.k; easing.type: Load.back } }
        width: p.big ? 470 : line.width + 34; height: p.big ? 136 : 38
        radius: p.big ? Math.min(p.cfg.radius, height / 2) : 19; color: p.skin
        Behavior on color { ColorAnimation { duration: 250 * Load.k } }
        Behavior on width { NumberAnimation { duration: p.cfg.animationMs * Load.k; easing.type: Load.back; easing.overshoot: p.cfg.overshoot } }
        Behavior on height { NumberAnimation { duration: p.cfg.animationMs * Load.k; easing.type: Load.back; easing.overshoot: p.cfg.overshoot } }
        Behavior on radius { NumberAnimation { duration: p.cfg.animationMs * Load.k } }
        Row {
            id: line
            anchors.horizontalCenter: parent.horizontalCenter; y: 11; height: 16; spacing: 12
            Row {
                visible: p.cfg.islandSpaces !== false; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                Repeater { model: p.cfg.workspaces; Rectangle { required property int index; width: index === 0 ? 20 : 7; height: 7; radius: 3.5; color: index === 0 ? p.cfg.color1 : Theme.alt("#4dffffff", Theme.fade(0.3)) } }
            }
            W { anchors.verticalCenter: parent.verticalCenter; text: "12:45" }
            W { visible: p.cfg.islandDate === true; anchors.verticalCenter: parent.verticalCenter; text: L.t("вт, 29"); opacity: 0.7 }
            Row { visible: p.cfg.islandWeather !== false; anchors.verticalCenter: parent.verticalCenter; spacing: 5; Icon { width: 16; height: 16; name: "cloud"; tint: p.cfg.color1 } W { text: "6°"; opacity: 0.8 } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 48; spacing: 10; opacity: p.big ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250 * Load.k } }
            Repeater {
                model: [["media", "play"], ["controls", "tune"], ["system", "bolt"], ["status", "bell"]].filter(b => p.cfg.columns.indexOf(b[0]) >= 0)
                Rectangle {
                    required property var modelData
                    required property int index
                    width: 100; height: 74; radius: Math.min(37, p.cfg.cardRadius); color: index === 0 ? p.cfg.color1 : Theme.alt("#22ffffff", Theme.fade(0.1))
                    Icon { anchors.centerIn: parent; width: 26; height: 26; name: parent.modelData[1]; tint: parent.index === 0 ? Theme.alt("#000000", Theme.bg) : Theme.alt("#ffffff", Theme.text) }
                }
            }
        }
    }
    // приклад завантаження обраного вигляду
    Rectangle {
        visible: p.page === 2; x: p.cfg.islandPos === "left" ? parent.width - width - 12 : 12; y: parent.height - 48; width: 150; height: 36; radius: 18; color: p.skin
        W { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "65%" }
        Rectangle { visible: p.cfg.progressStyle === "bar"; x: 56; y: 15; width: 80; height: 6; radius: 3; color: Theme.alt("#29ffffff", Theme.fade(0.16)); Rectangle { width: 52; height: 6; radius: 3; color: p.cfg.color1 } }
        Shape {
            visible: p.cfg.progressStyle === "ring"; x: 106; y: 4; width: 28; height: 28; preferredRendererType: Shape.CurveRenderer
            ShapePath { fillColor: "transparent"; strokeColor: p.cfg.color1; strokeWidth: 4; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 14; centerY: 14; radiusX: 11; radiusY: 11; startAngle: -90; sweepAngle: 234 } }
        }
    }
}
