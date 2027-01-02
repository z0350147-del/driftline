import QtQuick
import qs.qml.core

// де стоїть крапля ШІ: зменшений екран, по краях якого її тягнуть
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    readonly property int tall: 250
    width: 776; height: tall
    property bool east: cfg.aiEdge === "right"
    property real spot: cfg.aiSpot
    Connections { target: p.cfg; function onAiSpotChanged() { if (!m.pressed) p.spot = p.cfg.aiSpot } function onAiEdgeChanged() { if (!m.pressed) p.east = p.cfg.aiEdge === "right" } }
    Rectangle {
        id: scr
        anchors.horizontalCenter: parent.horizontalCenter; y: 62; width: 304; height: 171; radius: 16; color: Theme.fade(0.07); border { width: 1; color: Theme.fade(0.14) }
        Rectangle { y: 6; anchors.horizontalCenter: parent.horizontalCenter; width: 62; height: 10; radius: 5; color: Theme.fade(0.25) }
        Rectangle { visible: p.cfg.dockOn; anchors { bottom: p.cfg.dockPos === "bottom" ? parent.bottom : undefined; bottomMargin: 6; horizontalCenter: parent.horizontalCenter } y: p.cfg.dockPos === "top" ? 20 : 0; width: 90; height: 10; radius: 4; color: Theme.fade(0.14); opacity: p.cfg.dockPos === "bottom" || p.cfg.dockPos === "top" ? 1 : 0 }
        T { anchors.centerIn: parent; text: L.t("Потягни краплю"); opacity: m.pressed ? 0.2 : 0.45; font.pixelSize: 12; Behavior on opacity { NumberAnimation { duration: 160 * Load.k } } }
        Rectangle {
            id: drop
            x: p.east ? parent.width - width + 4 : -4; y: p.spot * scr.height - height / 2
            width: m.pressed || m.containsMouse ? 20 : 15; height: 46; radius: width / 2; color: p.cfg.color1
            Behavior on x { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
            Behavior on width { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
            Behavior on y { enabled: !m.pressed; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            Rectangle { anchors.centerIn: parent; width: 2.5; height: 16; radius: 1.25; color: Theme.bg }
        }
        MouseArea {
            id: m
            anchors.fill: parent; anchors.margins: -14; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            function put(e) { p.east = e.x - 14 > scr.width / 2; p.spot = Math.max(0.12, Math.min(0.88, (e.y - 14) / scr.height)) }
            onPressed: e => put(e)
            onPositionChanged: e => { if (pressed) put(e) }
            onReleased: { Sfx.pick(); p.changed("aiEdge", p.east ? "right" : "left"); p.changed("aiSpot", Number(p.spot.toFixed(3))) }
        }
    }
}
