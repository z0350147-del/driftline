import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// ті самі віджети на решті моніторів. Розкладка одна, тут вона цілком зменшується чи збільшується під екран
PanelWindow {
    id: w
    property var cfg
    property var s
    property var h
    property bool hush: false       // відкрито редактор: не заважаємо
    signal changed(var list)
    signal menu(real x, real y, var widget)
    readonly property size full: Qt.size(Screens.home?.width ?? width, Screens.home?.height ?? height)
    readonly property bool covered: Wm.monitors.values.find(o => o.name === w.screen?.name)?.activeWorkspace?.hasFullscreen ?? false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: Screens.over
    WlrLayershell.layer: WlrLayer.Bottom
    color: "transparent"
    MouseArea { anchors.fill: parent; enabled: w.cfg.deskMenu; acceptedButtons: Qt.RightButton; onClicked: ev => { const p = mapToItem(board, ev.x, ev.y), d = board.under(p.x, p.y); w.menu(ev.x, ev.y, d ? { id: d.id, type: d.type } : null) } }
    WidgetBoard {
        id: board
        anchors.centerIn: parent; width: w.full.width; height: w.full.height
        scale: Math.min(w.width / Math.max(1, width), w.height / Math.max(1, height))
        opacity: w.hush ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 260 * Load.k } }
        live: visible && !w.covered; cfg: w.cfg; s: w.s; h: w.h; list: WidgetKit.fit(w.cfg.widgets, w.cfg.deskSize, w.full.width, w.full.height)
        // скло показує шматок шпалери під собою: коли екран іншої форми, шматок був би не той
        frosted: WidgetKit.frosty(w.cfg, list) && Math.abs(w.width / Math.max(1, w.height) - width / Math.max(1, height)) < 0.02
        onCommit: l => w.changed(l)
    }
}
