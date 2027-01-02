import QtQuick

// картинка з кешу мініатюр; поки готується, місце м'яко мерехтить
Item {
    id: th
    property string path
    property bool late: false       // мініатюри нема надто довго: беремо оригінал
    readonly property bool ready: im.status === Image.Ready
    onPathChanged: late = false
    Rectangle {
        anchors.fill: parent; visible: !th.ready; color: Theme.text; opacity: 0.08
        SequentialAnimation on opacity {
            running: th.visible && !th.ready; loops: Animation.Infinite
            NumberAnimation { to: 0.16; duration: 520; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.06; duration: 520; easing.type: Easing.InOutSine }
        }
    }
    Image {
        id: im
        anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 480
        source: th.path && (Thumbs.map[th.path] || th.late) ? Thumbs.url(th.path) : ""
        onStatusChanged: if (status === Image.Error) { const p = th.path; Qt.callLater(() => Thumbs.miss(p)) }
        opacity: th.ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
    }
    Timer { interval: 4000; running: th.visible && th.path !== "" && !Thumbs.map[th.path]; onTriggered: th.late = true }
}
