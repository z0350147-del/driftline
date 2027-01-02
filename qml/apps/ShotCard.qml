import Quickshell
import QtQuick
import Quickshell.Widgets
import qs.qml.core

// картка результату в кутку: відкрити, домалювати, показати в теці, видалити
Rectangle {
    id: c
    property var cfg
    property var d: null            // { file, thumb, text, video, w, h }
    property bool open: false
    property bool saved: d ? !!d.file : false
    signal act(string what)
    readonly property size pic: Qt.size(284, Math.max(70, Math.min(190, (d?.h ?? 100) * 284 / Math.max(1, d?.w ?? 100))))
    width: 300; height: pic.height + 68; radius: 26; color: "#f2000000"; border { width: 1; color: "#26ffffff" }
    transform: Translate { x: c.open ? 0 : 340; Behavior on x { NumberAnimation { duration: 420 * Load.k; easing.type: c.open ? Easing.OutBack : Easing.InCubic } } }
    HoverHandler { id: hh }
    property real rest: 1
    onDChanged: rest = 1
    NumberAnimation on rest { id: life; from: 1; to: 0; duration: 7000; running: c.open && !!c.d; paused: running && hh.hovered; onFinished: if (c.rest <= 0) c.act("close") }
    function again() { rest = 1; life.restart() }
    ClippingRectangle {
        x: 8; y: 8; width: c.pic.width; height: c.pic.height; radius: 18; color: "#1c1c1e"
        Image { anchors.fill: parent; cache: false; asynchronous: false; fillMode: Image.PreserveAspectCrop; sourceSize.width: 600; source: c.d?.thumb ? "file://" + c.d.thumb + "?" + c.d.at : ""; scale: pm.containsMouse ? 1.05 : 1; Behavior on scale { NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } } }
        Rectangle { visible: !!c.d?.video; anchors.centerIn: parent; width: 54; height: 54; radius: 27; color: "#b3000000"; Icon { anchors.centerIn: parent; width: 26; height: 26; name: "play"; tint: "#ffffff" } }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; enabled: c.saved; cursorShape: Qt.PointingHandCursor; onClicked: c.act("open") }
    }
    Text { x: 18; y: c.pic.height + 26; text: c.d?.text ?? ""; color: "#ffffff"; font { pixelSize: 13; bold: true } }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 12; y: c.pic.height + 17; spacing: 6
        Repeater {
            model: (c.saved ? c.d?.video ? [["folder", "folder"], ["trash", "delete"]] : [["pen", "edit"], ["folder", "folder"], ["trash", "delete"]] : []).concat([["", "close"]])
            CapKey { required property var modelData; cfg: c.cfg; icon: modelData[0]; label: modelData[0] ? "" : "✕"; onClicked: c.act(modelData[1]) }
        }
    }
    // скільки ще побуде
    Rectangle { x: 26; y: parent.height - 7; width: (parent.width - 52) * c.rest; height: 3; radius: 1.5; color: c.cfg.color1; opacity: 0.8 }
}
