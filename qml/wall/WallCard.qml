import QtQuick
import qs.qml.core

// одна похила картка стрічки. Де стоїть і як нахилена, вирішує WallDeck
ShaderEffect {
    id: card
    property string path
    property bool late: false       // мініатюри нема надто довго: беремо оригінал
    property real mx: 0             // центр картки
    property real my: 0
    property size box: Qt.size(150, 300)
    property real skew: 0.16
    property real light: 1
    property real glow: 0
    property real shift: 0
    property real rad: 22
    property color accent: "#ffffff"
    property real shown: im.status === Image.Ready ? 1 : 0
    Behavior on shown { enabled: im.status === Image.Ready; NumberAnimation { duration: 200 * Load.k } }
    readonly property real ratio: im.implicitHeight > 0 ? im.implicitWidth / im.implicitHeight : 1.78
    readonly property size res: Qt.size(width, height)
    property var pic: im
    width: box.width + box.height * Math.abs(skew) + 72; height: box.height + 72
    x: mx - width / 2; y: my - height / 2
    onPathChanged: late = false
    fragmentShader: "../../shaders/card.frag.qsb"
    // серце в кутку: на головній картці його можна натиснути, на інших лише позначка
    property bool loved: false
    property real near: 0           // 1: головна картка
    readonly property point heart: Qt.point(width / 2 + box.width / 2 - 36 + (box.height / 2 - 36) * skew, height / 2 - box.height / 2 + 36)
    Rectangle {
        x: card.heart.x - width / 2; y: card.heart.y - height / 2; width: 30 + 8 * card.near; height: width; radius: width / 2; color: "#99000000"
        opacity: card.shown * (card.loved ? 1 : card.near); visible: opacity > 0.01
        Icon {
            anchors.centerIn: parent; width: parent.width * 0.52; height: width; name: "heart"; solid: card.loved; tint: card.loved ? card.accent : "#ffffff"
            scale: card.loved ? 1 : 0.88; Behavior on scale { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back; easing.overshoot: 4 } }
        }
    }
    Image {
        id: im
        visible: false; asynchronous: true; sourceSize.width: 480
        source: card.path && (Thumbs.map[card.path] || card.late) ? Thumbs.url(card.path) : ""
        onStatusChanged: if (status === Image.Error) { const p = card.path; Qt.callLater(() => Thumbs.miss(p)) }
    }
    Timer { interval: 4000; running: card.visible && card.path !== "" && !Thumbs.map[card.path]; onTriggered: card.late = true }
}
