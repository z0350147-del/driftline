import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

Scope {
    id: win
    property var cfg
    property bool open: false
    // перший кадр нового вікна найважчий: показуємо його непомітно, і лише тоді починаємо рух
    property bool up: false
    Timer { interval: 34; running: win.open && !win.up; onTriggered: win.up = true }
    signal picked(var theme)
    signal changed(string key, var value)

    // рядок теми з її справжньою назвою, якщо такі кольори є у списку
    function nameTheme(row) { const c = row.split("|").slice(1, 4).join("|").toLowerCase(); return view.themes.find(t => t.slice(1, 4).join("|").toLowerCase() === c)?.slice(0, 4).join("|") ?? row }
    function openPage(n) { open = true; view.page = n }
    function openLooks(tab) { view.looksTab = tab; openPage(12) }
    onOpenChanged: if (!open) up = false; else { view.reset(); Qt.callLater(view.forceActiveFocus) }

    // нові кольори: знімок старого вигляду лягає зверху й тане, а під ним усе міняється за один раз
    property var acts: []
    function blend(act) {
        if (!up || !view.visible) { act(); return }
        acts.push(act); melt.stop(); old.opacity = 1; old.scheduleUpdate(); late.restart()
    }
    function land() {
        late.stop()
        if (!acts.length) return
        const list = acts; acts = []
        for (const f of list) f()
        melt.restart()
    }
    Timer { id: late; interval: 120; onTriggered: win.land() }

    IpcHandler {
        target: "settings"
        function toggle(): void { win.open = !win.open }
        function page(n: int): void { win.openPage(n) }
    }
    FileView { id: list; path: Quickshell.shellPath("assets/themes.txt"); blockLoading: true }

    PanelWindow {
        visible: win.open || view.opacity > 0
        // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
        onBackingWindowVisibleChanged: if (!backingWindowVisible && win.open) win.open = false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent; color: "#000000"
            opacity: win.up ? 0.4 : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }
        }
        MouseArea { anchors.fill: parent; onClicked: win.open = false }

        // вікно виростає з острова
        SettingsView {
            id: view
            focus: true
            visible: win.open || opacity > 0     // закрите вікно нічого не анімує
            Keys.onEscapePressed: win.open = false
            anchors.horizontalCenter: parent.horizontalCenter
            y: win.up ? (parent.height - height) / 2 : 6
            scale: win.up ? 1 : 0.2
            transformOrigin: Item.Top
            opacity: win.up ? 1 : 0
            Behavior on y { NumberAnimation { duration: win.cfg.animationMs; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: win.cfg.animationMs; easing.type: Easing.OutBack; easing.overshoot: win.cfg.overshoot * 0.5 } }
            Behavior on opacity { NumberAnimation { duration: 220 } }
            cfg: win.cfg; desk: Qt.size(parent.width, parent.height)
            themes: list.text().trim().split("\n").map(l => l.split("|"))
            onPicked: t => win.blend(() => win.picked(t))
            onChanged: (k, v) => win.changed(k, v)
            onCloseRequested: win.open = false
        }
        ShaderEffectSource {
            id: old
            x: view.x; y: view.y; width: view.width; height: view.height; scale: view.scale; transformOrigin: Item.Top
            sourceItem: view; live: false; opacity: 0; visible: opacity > 0 && view.visible
            onScheduledUpdateCompleted: win.land()
            SequentialAnimation { id: melt; PauseAnimation { duration: 50 } NumberAnimation { target: old; property: "opacity"; to: 0; duration: 320; easing.type: Easing.OutCubic } }
        }
    }
}
