import QtQuick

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
    Behavior on shown { enabled: im.status === Image.Ready; NumberAnimation { duration: 200 } }
    readonly property real ratio: im.implicitHeight > 0 ? im.implicitWidth / im.implicitHeight : 1.78
    readonly property size res: Qt.size(width, height)
    property var pic: im
    width: box.width + box.height * Math.abs(skew) + 72; height: box.height + 72
    x: mx - width / 2; y: my - height / 2
    onPathChanged: late = false
    fragmentShader: "card.frag.qsb"
    Image {
        id: im
        visible: false; asynchronous: true; sourceSize.width: 480
        source: card.path && (Thumbs.map[card.path] || card.late) ? Thumbs.url(card.path) : ""
    }
    Timer { interval: 4000; running: card.visible && card.path !== "" && !Thumbs.map[card.path]; onTriggered: card.late = true }
}
