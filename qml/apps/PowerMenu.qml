import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

Scope {
    id: pm
    property var cfg
    property bool open: false
    property int sel: 0
    signal lockRequested()
    // яку кнопку зараз тримають (-1: жодну)
    property int held: -1
    onOpenChanged: held = -1
    function press(i) { held = i }
    readonly property var items: [["lock", L.t("Екран блокування"), "lock"], ["suspend", L.t("Сон"), "moon"], ["reboot", L.t("Перезапуск"), "restart"], ["poweroff", L.t("Вимкнути"), "power"]]
    function run(i) {
        open = false
        if (items[i][0] === "lock") lockRequested()
        else Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/sys.sh"), items[i][0]])
    }
    IpcHandler { target: "power"; function toggle(): void { pm.sel = 0; pm.open = !pm.open } }

    PanelWindow {
        visible: pm.open || root.opacity > 0
        // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
        onBackingWindowVisibleChanged: if (!backingWindowVisible && pm.open) pm.open = false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: pm.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        Rectangle {
            id: root
            anchors.fill: parent; color: "#b3000000"
            opacity: pm.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260 * Load.k } }
            focus: true
            Keys.onEscapePressed: pm.open = false
            Keys.onLeftPressed: pm.sel = (pm.sel + 3) % 4
            Keys.onRightPressed: pm.sel = (pm.sel + 1) % 4
            Keys.onReturnPressed: e => { if (!e.isAutoRepeat) pm.press(pm.sel) }
            Keys.onReleased: e => { if (e.key === Qt.Key_Return && !e.isAutoRepeat) pm.held = -1 }
            MouseArea { anchors.fill: parent; onClicked: pm.open = false }
            Row {
                anchors.centerIn: parent; spacing: 28
                Repeater {
                    model: pm.items
                    Rectangle {
                        id: btn
                        required property var modelData
                        required property int index
                        readonly property bool on: pm.sel === index
                        width: 168; height: 190; radius: on ? 84 : 32
                        color: pm.cfg.background
                        border { width: on ? 3 : 0; color: pm.cfg.color1 }
                        property real level: 0
                        property real phase: 0
                        readonly property bool holding: pm.held === index && pm.open
                        onHoldingChanged: {
                            fill.stop(); drain.stop()
                            Sfx.hold(holding)
                            if (holding) { fill.duration = 1500 * (1 - level); fill.start() }
                            else if (pm.open) drain.start()
                            else level = 0
                        }
                        onLevelChanged: wave.requestPaint()
                        onPhaseChanged: wave.requestPaint()
                        NumberAnimation { id: fill; target: btn; property: "level"; to: 1; onFinished: { Sfx.hold(false); btn.level = 0; pm.run(btn.index) } }
                        NumberAnimation { id: drain; target: btn; property: "level"; to: 0; duration: 450; easing.type: Easing.OutCubic }
                        NumberAnimation on phase { from: 0; to: 6.2832; duration: 900; loops: Animation.Infinite; running: btn.level > 0 }
                        Canvas {
                            id: wave
                            anchors.fill: parent
                            onPaint: {
                                const c = getContext("2d")
                                c.reset()
                                if (btn.level <= 0) return
                                c.beginPath()
                                c.roundedRect(0, 0, width, height, btn.radius, btn.radius)
                                c.clip()
                                const top = height - (height + 16) * btn.level
                                const layer = (shift, alpha) => {
                                    c.globalAlpha = alpha
                                    c.fillStyle = pm.cfg.color1
                                    c.beginPath()
                                    c.moveTo(0, height)
                                    for (let px = 0; px <= width + 4; px += 4)
                                        c.lineTo(px, top + 8 + Math.sin(px / 28 + btn.phase + shift) * 7)
                                    c.lineTo(width, height)
                                    c.fill()
                                }
                                layer(2.2, 0.4)
                                layer(0, 1)
                            }
                        }
                        scale: pm.open ? (on ? 1.12 : 1) : 0.4
                        Behavior on radius { NumberAnimation { duration: 350 * Load.k; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 200 * Load.k } }
                        Behavior on scale { SequentialAnimation {
                            PauseAnimation { duration: btn.index * 40 }
                            NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } } }
                        PowerIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 50; name: btn.modelData[2]; active: btn.on && pm.open; tint: btn.level > 0.6 ? Theme.bg : Theme.text }
                        T { anchors.horizontalCenter: parent.horizontalCenter; y: 134; width: 126; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: btn.modelData[1]; color: btn.level > 0.25 ? Theme.bg : Theme.text; font.pixelSize: 16 }
                        T { anchors.horizontalCenter: parent.horizontalCenter; y: 162; visible: btn.on; text: btn.holding ? L.t("Тримай…") : L.t("Затисни"); font.pixelSize: 11; color: btn.level > 0.1 ? Theme.bg : Theme.text }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: pm.sel = btn.index; onPressed: pm.press(btn.index); onReleased: pm.held = -1; onCanceled: pm.held = -1 }
                    }
                }
            }
        }
    }
}
