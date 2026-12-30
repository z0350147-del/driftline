import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property string txt: d.text || L.t("Вибери мене в редакторі й напиши щось")
    Item { visible: v.look === "paper"; anchors.fill: parent
        Rectangle { id: sheet; anchors.fill: parent; anchors.margins: 12; radius: 6; color: v.accent; antialiasing: true
            transform: Translate { id: bob }
            SequentialAnimation { running: v.live && v.visible && v.look === "paper"; paused: running && Load.heavy; loops: Animation.Infinite; NumberAnimation { target: bob; property: "y"; to: -4; duration: 1800; easing.type: Easing.InOutSine } NumberAnimation { target: bob; property: "y"; to: 2; duration: 1800; easing.type: Easing.InOutSine } }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -8; width: 70; height: 20; color: Qt.alpha(Theme.text, 0.35) }
            T { anchors.fill: parent; anchors.margins: 18; anchors.topMargin: 24; text: v.txt; color: Theme.bg; wrapMode: Text.Wrap; fontSizeMode: Text.Fit; minimumPixelSize: 11; font { pixelSize: 22; bold: true } } } }
    Item { visible: v.look === "glass"; anchors.fill: parent
        Rectangle { x: 18; y: 20; width: 4; height: 100; radius: 2; color: v.accent }
        T { x: 38; y: 18; width: 222; height: 104; verticalAlignment: Text.AlignVCenter; text: v.txt; wrapMode: Text.Wrap; fontSizeMode: Text.Fit; minimumPixelSize: 11; font.pixelSize: 19 } }
    T { visible: v.look === "line"; anchors.fill: parent; anchors.margins: 18; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: v.txt; color: v.accent; fontSizeMode: Text.Fit; wrapMode: Text.Wrap; maximumLineCount: 2; minimumPixelSize: 12; font { pixelSize: 40; bold: true } }
}
