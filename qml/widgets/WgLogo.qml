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
    Logo { visible: v.look === "mark"; anchors.fill: parent; anchors.margins: 14; c1: v.accent; running: v.live && visible }
    Wordmark { visible: v.look === "name"; anchors.centerIn: parent; size: 42; color: Theme.text; running: v.live && visible }
    Logo { visible: v.look === "both"; anchors.horizontalCenter: parent.horizontalCenter; y: 24; width: 160; height: 160; c1: v.accent; running: v.live && visible }
    Wordmark { visible: v.look === "both"; anchors.horizontalCenter: parent.horizontalCenter; y: 202; size: 32; color: Theme.text; running: v.live && visible }
}
