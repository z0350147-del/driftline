import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// піпетка: застиглий екран, лупа під курсором, клац копіює код кольору
Scope {
    id: pip
    property var cfg
    property var tools
    property var screen: Quickshell.screens[0]
    property bool up: false
    property int stamp: 0
    property string kind: "hex"         // hex, rgb, hsl
    property var recent: []
    readonly property string still: Quickshell.env("XDG_RUNTIME_DIR") + "/driftline-pipette.ppm"
    FileView { id: store; path: Quickshell.statePath("colors.json"); blockLoading: true; printErrors: false
        onLoaded: try { const d = JSON.parse(text()); pip.recent = d.recent ?? []; pip.kind = d.kind ?? "hex" } catch (e) {} }
    function keep() { store.setText(JSON.stringify({ recent: recent, kind: kind })) }

    function start() {
        if (up || grab.running) return
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        grab.command = ["grim", "-o", screen.name, "-t", "ppm", still]; grab.running = true
    }
    Process { id: grab; onExited: code => { if (code) { pip.tools.told("pipette", L.t("Знімок не вдався"), "✕"); return } pip.stamp++; pip.up = true; view.begin() } }
    function hex(c) { return "#" + [c.r, c.g, c.b].map(x => Math.round(x * 255).toString(16).padStart(2, "0")).join("") }
    function code(h) {
        const c = Qt.color(h), n = x => Math.round(x * 255)
        return kind === "rgb" ? "rgb(" + [n(c.r), n(c.g), n(c.b)].join(", ") + ")"
            : kind === "hsl" ? "hsl(" + Math.round(Math.max(0, c.hslHue) * 360) + ", " + Math.round(c.hslSaturation * 100) + "%, " + Math.round(c.hslLightness * 100) + "%)" : h
    }
    function take(h) {
        const text = code(h)
        Quickshell.execDetached(["wl-copy", "--", text])
        recent = [h].concat(recent.filter(x => x !== h)).slice(0, 8); keep()
        up = false; Sfx.pick(); tools.told("pipette", text, "✓")
    }

    PanelWindow {
        screen: pip.screen; visible: pip.up
        // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
        onBackingWindowVisibleChanged: if (!backingWindowVisible && pip.up) pip.up = false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over; color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "driftline-capture"
        WlrLayershell.keyboardFocus: pip.up ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        PipetteView { id: view; anchors.fill: parent; pip: pip; focus: true; shot: pip.up ? "file://" + pip.still + "?" + pip.stamp : "" }
    }
}
