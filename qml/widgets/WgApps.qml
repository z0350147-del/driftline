import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core
import qs.qml.dock

// програми з дока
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
    DockLib { id: lib }
    readonly property var list: { DesktopEntries.applications.values; return lib.pinned(cfg.dockApps).slice(0, look === "row" ? 6 : 9) }
    T { anchors.centerIn: parent; visible: !v.list.length; text: L.t("Додай програми на панель"); opacity: 0.55 }
    Grid { anchors.centerIn: parent; spacing: v.look === "row" ? 10 : 14; columns: v.look === "row" ? 6 : 3
        Repeater { model: v.list; Item {
            id: a
            required property string modelData
            required property int index
            readonly property var entry: lib.entryFor(modelData)
            width: 48; height: 48; transform: Appear { delay: a.index * 40 }
            IconImage { anchors.fill: parent; asynchronous: true; source: Quickshell.iconPath(a.entry?.icon ?? "", "application-x-executable"); scale: am.pressed ? 0.85 : am.containsMouse ? 1.14 : 1; Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } } }
            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); Screens.open(a.entry) } }
        } } }
}
