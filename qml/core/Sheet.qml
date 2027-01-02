import Quickshell
import Quickshell.Wayland
import QtQuick

// спливне вікно по центру: лаунчер, буфер обміну
PanelWindow {
    id: sheet
    property var cfg
    property bool open: false
    property real boxWidth: 520
    property real boxHeight: 440
    default property alias content: inside.data
    signal dismissed()
    visible: open || box.opacity > 0
    // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
    onBackingWindowVisibleChanged: if (!backingWindowVisible && open) dismissed()
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: Screens.over
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; onClicked: sheet.dismissed() }
    Rectangle {
        id: box
        width: sheet.boxWidth; height: sheet.boxHeight
        anchors.horizontalCenter: parent.horizontalCenter
        y: sheet.open ? 90 : 50
        opacity: sheet.open ? 1 : 0
        scale: sheet.open ? 1 : 0.92
        radius: sheet.cfg.radius
        color: sheet.cfg.background
        border { width: 2; color: sheet.cfg.accent }
        Behavior on y { NumberAnimation { duration: sheet.cfg.animationMs * Load.k; easing.type: Load.back } }
        Behavior on scale { NumberAnimation { duration: sheet.cfg.animationMs * Load.k; easing.type: Load.back } }
        Behavior on opacity { NumberAnimation { duration: 200 * Load.k } }
        MouseArea { anchors.fill: parent }
        Item { id: inside; anchors.fill: parent }
    }
}
