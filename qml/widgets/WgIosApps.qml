import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core
import qs.qml.dock

// папка з програмами дока
Ios {
    id: v
    readonly property bool wide: look === "medium"
    DockLib { id: lib }
    readonly property var list: { DesktopEntries.applications.values; return lib.pinned(cfg.dockApps).slice(0, wide ? 8 : 4) }
    T { anchors.centerIn: parent; visible: !v.list.length; width: parent.width - 36; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: v.soft(0.55); text: L.t("Додай програми на панель") }
    Grid { anchors.centerIn: parent; columns: v.wide ? 4 : 2; columnSpacing: v.wide ? 20 : 16; rowSpacing: v.wide ? 8 : 16
        Repeater { model: v.list; Item {
            id: a
            required property string modelData
            readonly property var entry: lib.entryFor(modelData)
            width: 60; height: v.wide ? 68 : 60
            AppIcon { anchors.horizontalCenter: parent.horizontalCenter; width: v.wide ? 48 : 58; height: width; asynchronous: true; icon: a.entry?.icon ?? ""; scale: am.pressed ? 0.85 : am.containsMouse ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } } }
            T { visible: v.wide; y: 51; x: -8; width: 76; horizontalAlignment: Text.AlignHCenter; color: v.ink; maximumLineCount: 1; text: a.entry?.name ?? ""; font.pixelSize: 11 }
            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); Screens.open(a.entry) } } } } }
}
