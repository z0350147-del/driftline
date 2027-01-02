import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

PanelWindow {
    id: w
    property string source: ""
    property var cfg
    property bool wait: false       // поки грає заставка, шпалера трохи наближена
    property bool quick: false      // обирач сам показав перехід: міняємо одразу
    property string shown           // що справді на екрані, коли перехід скінчився
    visible: source !== ""
    anchors { top: true; bottom: true; left: true; right: true }
    property var place
    screen: place
    exclusiveZone: Screens.over
    // найнижчий шар: інакше після запуску шпалера може лягти поверх віджетів
    WlrLayershell.layer: WlrLayer.Background
    mask: Region {}
    color: "transparent"

    WallFx {
        id: fx
        anchors.fill: parent
        kind: Load.low ? "fade" : w.cfg.wallAnim; ms: w.quick ? 1 : Load.low ? Math.min(450, w.cfg.wallAnimMs) : w.cfg.wallAnimMs; accent: w.cfg.color1
        onBusyChanged: if (!busy) w.shown = String(front.source)
        scale: w.wait ? 1.14 : 1
        Behavior on scale { NumberAnimation { duration: 1700 * Load.k; easing.type: Easing.OutCubic } }
    }
    // 1 січня: новорічна шпалера, а поверх сяйво, сніг і гірлянда. Обере людина іншу шпалеру, то лишиться її, лише святкова
    Loader {
        anchors.fill: parent; active: !!w.cfg.nyBefore?.now
        sourceComponent: Item {
            readonly property bool ours: w.cfg.nyBefore?.wall === w.cfg.wallpaper
            Image { id: pic; anchors.fill: parent; visible: parent.ours; asynchronous: true; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(w.width, w.height); source: parent.ours ? Qt.resolvedUrl("../../walls/newyear.jpg") : "" }
            Feast { anchors.fill: parent; accent: w.cfg.color1; night: pic.visible && pic.status === Image.Ready ? 0.3 : 1 }
        }
    }
    function put() { fx.source = source ? "file://" + encodeURI(source).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
    // коло й крапля починаються там, де курсор
    onSourceChanged: { if (cfg.wallFrom === "cursor" && String(fx.front.source) !== "") cursor.running = true; else { fx.origin = Qt.point(0.5, 0.5); put() } }
    Process {
        id: cursor
        command: Wm.ctl.concat(["cursorpos"])
        stdout: StdioCollector { onStreamFinished: {
            const c = text.split(",").map(Number)
            fx.origin = c.length === 2 && !isNaN(c[0] + c[1]) ? Qt.point(Math.max(0, Math.min(1, (c[0] - w.screen.x) / Screens.of(w.screen) / w.width)), Math.max(0, Math.min(1, (c[1] - w.screen.y) / Screens.of(w.screen) / w.height))) : Qt.point(0.5, 0.5)
            w.put()
        } }
    }
}
