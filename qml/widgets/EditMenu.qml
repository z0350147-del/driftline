import QtQuick
import qs.qml.core

// список «Ще» у смужці редактора: рядки з назвами замість значків
Rectangle {
    id: m
    property var cfg
    property var rows: []           // [значок, назва, клавіша, код, небезпечний]
    property bool open: false
    signal picked(string what)
    property real k: open ? 1 : 0
    Behavior on k { NumberAnimation { duration: 220 * Load.k; easing.type: Easing.OutCubic } }
    visible: k > 0.01; opacity: k; transform: Translate { y: -10 * (1 - m.k) }
    width: 280; height: col.height + 16; radius: 24; color: "#000000"; border { width: 1; color: "#26ffffff" }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: {} }
    Column {
        id: col
        x: 8; y: 8; width: parent.width - 16
        Repeater { model: m.rows
            Rectangle { id: r; required property var modelData; width: col.width; height: 40; radius: 16; color: rm.containsMouse ? modelData[4] ? "#d9485f" : "#2c2c2e" : "transparent"
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: r.modelData[0]; tint: "#ffffff" }
                Text { x: 42; width: parent.width - 96; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: r.modelData[1]; color: "#ffffff"; font.pixelSize: 13 }
                Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: r.modelData[2]; color: "#80ffffff"; font.pixelSize: 12 }
                MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); m.open = false; m.picked(r.modelData[3]) } } } }
    }
}
