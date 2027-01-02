import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

Scope {
    id: w
    readonly property var view: box.item?.view ?? null
    readonly property var old: box.item?.old ?? null
    property int page: 0
    property int looksTab: 0
    property var cfg
    property bool open: false
    // сторінки будуються одразу після запуску, частинами у вільний час: інакше перше відкриття чекало б на них
    Timer { interval: 2500; running: !box.active; onTriggered: box.active = true }
    // вікно зникає за таймером, а не за прозорістю: якщо кадри спиняться (стартує браузер), воно не застрягне на екрані
    Timer { id: fading; interval: 320 }
    // перший кадр нового вікна найважчий: показуємо його непомітно, і лише тоді починаємо рух
    property bool up: false
    Timer { interval: 34; running: w.open && !w.up && !!w.view; onTriggered: w.up = true }
    // з налаштувань відкрили сайт: вони лишаються поруч, не темнять екран і не забирають мишу й клавіші в інших вікон, доки їх не закриють
    property bool beside: false
    signal picked(var theme)
    signal changed(string key, var value)

    // рядок теми з її справжньою назвою, якщо такі кольори є у списку
    function nameTheme(row) { const c = row.split("|").slice(1, 4).join("|").toLowerCase(); return themes.find(t => t.slice(1, 4).join("|").toLowerCase() === c)?.slice(0, 4).join("|") ?? row }
    readonly property var themes: list.text().trim().split("\n").map(l => l.split("|"))
    function openPage(n) { open = true; if (view) view.page = n; else page = n }
    function openLooks(tab) { if (view) view.looksTab = tab; else looksTab = tab; openPage(12) }
    onOpenChanged: { if (!open) { up = false; beside = false; fading.restart() } else if (view) greet(); else box.active = true }
    onViewChanged: if (view) { view.looksTab = looksTab; view.page = page; if (open) greet() }
    function greet() { view.reset(); Qt.callLater(() => view?.forceActiveFocus()) }

    // нові кольори: знімок старого вигляду лягає зверху й тане, а під ним усе міняється за один раз
    property var acts: []
    function blend(act) {
        if (!up || !view?.visible) { act(); return }
        acts.push(act); old.melt.stop(); old.opacity = 1; old.scheduleUpdate(); late.restart()
    }
    function land() {
        late.stop()
        if (!acts.length) return
        const list = acts; acts = []
        for (const f of list) f()
        old?.melt.restart()
    }
    Timer { id: late; interval: 120; onTriggered: w.land() }

    IpcHandler {
        target: "settings"
        function toggle(): void { w.open = !w.open }
        function page(n: int): void { w.openPage(n) }
    }
    FileView { id: list; path: Quickshell.shellPath("assets/themes.txt"); blockLoading: true }

    PanelWindow {
        visible: w.open || fading.running
        // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
        onBackingWindowVisibleChanged: if (!backingWindowVisible && w.open) w.open = false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: !w.open ? WlrKeyboardFocus.None : w.beside ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive
        mask: w.beside && w.view ? body : null
        Region { id: body; x: w.view?.x ?? 0; y: w.view?.y ?? 0; width: w.view?.width ?? 0; height: w.view?.height ?? 0; radius: w.view?.radius ?? 0 }

        Rectangle {
            anchors.fill: parent; color: "#000000"
            opacity: w.up && !w.beside ? 0.4 : 0
            Behavior on opacity { NumberAnimation { duration: 250 * Load.k } }
        }
        MouseArea { anchors.fill: parent; onClicked: w.open = false }

        Loader { id: box; active: false; anchors.fill: parent; focus: true; asynchronous: true; sourceComponent: SettingsStage { win: w; focus: true } }
    }
}
