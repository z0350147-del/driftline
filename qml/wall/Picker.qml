import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// вікно обирача шпалер. Поки закрите, всередині нічого нема
Scope {
    id: p
    property var cfg
    property bool open: false
    property bool live: false
    property string desk: ""            // що зараз на столі
    property string was: ""
    property bool landing: false        // стіл міняється під вікном, тому без переходу
    signal changed(string key, var value)
    onOpenChanged: {
        if (open) { live = false; landing = false; live = true }
        else if (box.item && !box.item.leaving) box.item.leave()
    }

    IpcHandler {
        target: "wallpapers"
        function toggle(): void { p.open = !p.open }
    }

    PanelWindow {
        visible: p.live
        // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
        onBackingWindowVisibleChanged: if (!backingWindowVisible && p.live) { p.open = false; p.live = p.landing = false }
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over
        color: "transparent"
        mask: p.open ? null : none
        Region { id: none }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: p.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Loader {
            id: box
            anchors.fill: parent; active: p.live; focus: true
            sourceComponent: WallDeck {
                cfg: p.cfg
                folder: p.cfg.wallpaperDir || Thumbs.walls
                settled: !p.landing || p.desk !== p.was
                onChanged: (k, v) => p.changed(k, v)
                onApplied: path => { p.was = p.desk; p.landing = true; p.changed("_setwall", path); p.open = false }
                onClosed: p.open = false
                onGone: { p.live = false; p.landing = false }
            }
        }
    }
}
