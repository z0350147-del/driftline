import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import qs.qml.core
import qs.qml.lock

// зменшений екран блокування: пароль сам себе набирає у вибраному вигляді, тож видно, які будуть символи
ClippingRectangle {
    id: p
    property var cfg
    radius: 24; color: "#141019"
    readonly property color a: cfg.color1
    readonly property string look: cfg.lockPass ?? "shapes"
    onLookChanged: at = 0
    // набрав, перевірка, раз пустило, раз ні
    property int at: 0
    readonly property int beat: at % 34
    readonly property bool fail: at >= 34
    readonly property bool over: beat > 21 && beat < 29
    Timer { interval: 170; repeat: true; running: p.visible; onTriggered: p.at = (p.at + 1) % 68 }

    Image { id: bg; anchors.fill: parent; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; source: Thumbs.url(p.cfg.lockWall || p.cfg.wallpaper) }
    MultiEffect { anchors.fill: parent; source: bg; autoPaddingEnabled: false; blurEnabled: true; blurMax: 40; blur: p.cfg.lockBlur ?? 0.8 }
    Rectangle { anchors.fill: parent; color: "#07060b"; opacity: 0.12 + 0.45 * (p.cfg.lockDim ?? 1); Behavior on opacity { NumberAnimation { duration: 200 } } }
    component W: Text { color: "#ffffff"; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 12 }

    W { anchors.horizontalCenter: parent.horizontalCenter; y: 6; text: "12:45"; font { pixelSize: 34; weight: Font.Light; letterSpacing: 2 } }
    ClippingRectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: 52; width: 48; height: 48; radius: 24; color: "#1a1426"
        W { anchors.centerIn: parent; text: String(p.cfg.nick || Quickshell.env("USER")).charAt(0).toUpperCase(); font.pixelSize: 20 }
        Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 160; source: Thumbs.url(p.cfg.avatar) }
    }
    Rectangle {
        id: field
        anchors.horizontalCenter: parent.horizontalCenter; y: 110; width: 400; height: 54; radius: 27; color: "#b30d0b14"
        border { width: 1.5; color: p.over ? p.fail ? "#ff5a6a" : "#6ee7a8" : p.beat > 1 ? p.a : "#40ffffff" } Behavior on border.color { ColorAnimation { duration: 200 } }
        Rectangle { x: 7; y: 7; width: 40; height: 40; radius: 20; color: "#14ffffff"; Icon { anchors.centerIn: parent; width: 18; height: 18; name: "eye"; tint: "#ffffff" } }
        Rectangle { x: parent.width - 47; y: 7; width: 40; height: 40; radius: 20; color: p.beat > 1 ? p.a : "#14ffffff"; Behavior on color { ColorAnimation { duration: 200 } } Icon { anchors.centerIn: parent; width: 18; height: 18; name: "arrow"; tint: p.beat > 1 ? "#0d0b14" : "#ffffff" } }
        W { anchors.centerIn: parent; text: L.t("Пароль"); font.pixelSize: 14; opacity: p.beat < 2 || p.beat > 29 ? 0.5 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
        LockInput {
            anchors.centerIn: parent; width: 400; height: 72; scale: 0.72
            look: p.look; a: p.a; b: LockKit.second(p.a)
            length: p.beat < 2 || p.beat > 21 ? 0 : Math.min(9, p.beat - 1)
            busy: p.beat > 15 && p.beat <= 21; good: !p.fail && p.over; bad: p.fail && p.over
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; y: 176; spacing: 8
        Repeater {
            model: [["lock", L.t("Екран блокування"), p.cfg.lockMin], ["sun", L.t("Екран гасне"), p.cfg.screenMin], ["moon", L.t("Сон"), p.cfg.sleepMin]]
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool on: modelData[2] > 0
                width: line.width + 24; height: 28; radius: 14; color: "#b30d0b14"; opacity: on ? 1 : 0.65
                Row {
                    id: line
                    anchors.centerIn: parent; spacing: 7
                    Icon { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; name: chip.modelData[0]; tint: chip.on ? p.a : "#ffffff" }
                    W { anchors.verticalCenter: parent.verticalCenter; text: chip.modelData[1] + ": " + (chip.on ? L.t("через ") + chip.modelData[2] + L.t(" хв") : L.t("вимкнено")) }
                }
            }
        }
    }
}
