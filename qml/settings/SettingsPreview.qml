import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import qs.qml.core

// живе прев'ю: показує, як буде виглядати те, що зараз налаштовуєш
ClippingRectangle {
    id: p
    property var cfg
    property int page
    radius: 24; color: "#141019"
    readonly property string wall: (page === 10 && cfg.lockWall) || cfg.wallpaper

    Image { id: bg; anchors.fill: parent; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; source: p.wall ? "file://" + encodeURI(p.wall) : "" }
    MultiEffect {
        anchors.fill: parent; source: bg; autoPaddingEnabled: false
        blurEnabled: p.page !== 7; blurMax: 40
        blur: p.page === 10 ? p.cfg.lockBlur : 0.7
        brightness: p.page === 7 ? -0.05 : -0.2
    }

    component W: Text { color: "#ffffff"; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 12 }

    // ── сповіщення ──
    Item {
        id: notif
        anchors.fill: parent; visible: p.page === 7
        readonly property string pos: p.cfg.notifPos
        readonly property bool docked: pos === "island"
        readonly property real at: p.cfg.islandPos === "left" ? 0 : p.cfg.islandPos === "right" ? 1 : 0.5
        property bool shown: true
        onPosChanged: { shown = false; loop.restart(); soon.restart() }
        Timer { id: soon; interval: 250; onTriggered: notif.shown = true }
        Timer { id: loop; interval: 2600; repeat: true; running: notif.visible; onTriggered: notif.shown = !notif.shown }

        Rectangle {
            x: 10 + (parent.width - width - 20) * notif.at; y: 8; width: 110; height: 24; radius: 12; color: "#000000"
            Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.OutBack } }
            W { anchors.centerIn: parent; text: "12:45"; font.bold: true }
        }
        // на острові: та сама "вода", що й у справжніх сповіщень
        readonly property real ix: 10 + (width - 130) * at
        property real flow: docked && shown && !quiet ? 1 : 0
        readonly property bool quiet: p.cfg.dnd === true
        Behavior on flow { NumberAnimation { duration: 850; easing.type: Easing.InOutSine } }
        readonly property real spread: { const q = Math.max(0, Math.min(1, (notif.flow - 0.3) / 0.7)) - 1; return 1 + 2.4 * q * q * q + 1.4 * q * q }
        readonly property rect dropRect: Qt.rect(ix + 55 - (70 + 200 * spread) / 2, 12 + 36 * notif.flow, 70 + 200 * spread, 20 + 36 * spread)
        Goo {
            visible: notif.docked
            island: Qt.rect(notif.ix, 8, 110, 24); islandRadius: 12
            drop: notif.dropRect; dropRadius: 26
            stick: 48 * (1 - Math.max(0, Math.min(1, (notif.flow - 0.8) / 0.2)))
        }
        Rectangle {
            id: toast
            width: notif.docked ? notif.dropRect.width : 270
            height: notif.docked ? notif.dropRect.height : 56
            radius: Math.min(26, height / 2); clip: true
            color: notif.docked ? "transparent" : "#000000"
            x: notif.docked ? notif.dropRect.x : notif.pos === "left" ? (notif.shown ? 10 : -width - 10) : (notif.shown ? parent.width - width - 10 : parent.width + 10)
            y: notif.docked ? notif.dropRect.y : 8
            opacity: notif.quiet ? 0 : notif.docked ? Math.max(0, (notif.flow - 0.7) / 0.3) : 1
            Behavior on x { enabled: !notif.docked; NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
            Rectangle { x: 10; y: 10; width: 36; height: 36; radius: 18; color: p.cfg.color1; W { anchors.centerIn: parent; text: "D"; color: "#141019"; font.bold: true } }
            W { x: 56; y: 11; text: "Driftline"; font.bold: true }
            W { x: 56; y: 29; text: L.t("Ось так буде виглядати"); opacity: 0.7 }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 34
            width: info.implicitWidth + 24; height: 26; radius: 13; color: "#cc000000"
            W { id: info; anchors.centerIn: parent; text: p.cfg.dnd ? L.t("Не турбувати: вікон і звуку не буде") : L.t("Висить ") + p.cfg.notifSec + L.t(" с") + (p.cfg.notifSound ? L.t(", зі звуком") : L.t(", без звуку")) }
        }
    }

    // ── замок і бездіяльність ──
    Item {
        anchors.fill: parent; visible: p.page === 10
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; y: 8; spacing: 2
            W { anchors.horizontalCenter: parent.horizontalCenter; text: "12:45"; font { pixelSize: 40; weight: Font.Light } }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 190; height: 28; radius: 14; color: "#a60d0b14"; border { width: 1; color: p.cfg.color1 }
                W { anchors.centerIn: parent; text: L.t("Пароль"); opacity: 0.6 } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 56; spacing: 8
            Repeater {
                model: [["lock", L.t("Екран блокування"), p.cfg.lockMin], ["sun", L.t("Екран гасне"), p.cfg.screenMin], ["moon", L.t("Сон"), p.cfg.sleepMin]]
                Rectangle {
                    required property var modelData
                    width: 190; height: 44; radius: 14; color: "#cc0d0b14"
                    opacity: modelData[2] > 0 ? 1 : 0.55
                    Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: parent.modelData[0]; tint: parent.modelData[2] > 0 ? p.cfg.color1 : "#ffffff" }
                    W { x: 46; y: 6; text: parent.modelData[1]; font.bold: true }
                    W { x: 46; y: 24; text: parent.modelData[2] > 0 ? L.t("через ") + parent.modelData[2] + L.t(" хв") : L.t("вимкнено"); opacity: 0.7 }
                }
            }
        }
    }
}
