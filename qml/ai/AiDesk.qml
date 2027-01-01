import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.qml.core

// вікно-дзеркало столу ШІ: видно, що він там робить, а за потреби ним можна керувати самому
Scope {
    id: d
    property var cfg
    readonly property string title: "Driftline AI desk"
    property int at: 0          // на який стіл кладемо вікно
    property bool shown: false
    property bool hand: false   // миша й клавіатура людини йдуть на стіл ШІ

    // правило ставиться до появи вікна: воно одразу на своєму столі й не смикає людину туди
    function open() {
        if (!Ai.space) return
        shown = false; at = Ai.space
        rule.command = ["hyprctl", "eval", "hl.window_rule({ name = 'driftline-ai-desk', match = { title = '^" + title + "$' }, workspace = '" + at + " silent', no_initial_focus = true })"]
        rule.running = true
    }
    Process { id: rule; onExited: d.shown = Ai.space > 0 }
    Connections {
        target: Ai
        function onSpaceShow() { d.open() }
        function onSpaceChanged() { if (!Ai.space) { d.shown = false; d.hand = false } }
    }

    LazyLoader {
        active: d.shown
        FloatingWindow {
            id: win
            title: d.title
            color: Theme.bg
            implicitWidth: 1000; implicitHeight: 640
            visible: true
            onClosed: { d.shown = false; d.hand = false }      // закрили лише дзеркало: стіл і далі працює
            readonly property var top: Hyprland.toplevels.values.find(t => t.title === d.title) ?? null
            readonly property int where: top?.workspace?.id ?? d.at
            // кадри беремо лише коли на вікно дивляться
            readonly property bool looked: Hyprland.monitors.values.some(m => m.activeWorkspace?.id === where)
            property bool waiting: false
            property int missed: 0
            Timer {
                interval: 150; repeat: true; triggeredOnStart: true; running: Ai.spaceReady && win.looked
                onRunningChanged: win.waiting = false
                onTriggered: if (!win.waiting || ++win.missed > 30) { win.waiting = true; win.missed = 0; Ai.desk({ do: "frame" }) }
            }
            Connections {
                target: Ai
                function onSpaceShotChanged() {
                    win.waiting = false
                    if (Ai.spaceShot > 0) { screen.source = ""; screen.source = "file://" + Ai.spaceFrame }
                }
            }

            Item {
                id: bar
                x: 14; width: parent.width - 28; height: 54
                Icon { id: sign; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: "desk"; tint: d.cfg.color1 }
                T {
                    anchors { left: sign.right; leftMargin: 10; right: buttons.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: d.hand ? L.t("Керуєш ти: клацай і друкуй у вікні") : Ai.asking && Ai.own ? L.t("ШІ чекає на дозвіл") : Ai.busy && Ai.own ? Ai.step || L.t("ШІ працює…") : L.t("Стіл ШІ чекає на завдання")
                }
                Row {
                    id: buttons
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
                    Btn { cfg: d.cfg; visible: Ai.busy && Ai.own; label: L.t("Зупинити ШІ"); onClicked: Ai.stop() }
                    Btn { cfg: d.cfg; icon: "cursor"; on: d.hand; label: L.t("Керувати самому"); onClicked: { d.hand = !d.hand; keys.forceActiveFocus() } }
                    Btn { cfg: d.cfg; label: L.t("Вимкнути стіл"); onClicked: Ai.freeSpace() }
                }
            }
            Image {
                id: screen
                anchors { fill: parent; margins: 10; topMargin: bar.height }
                fillMode: Image.PreserveAspectFit; cache: false
            }
            T { visible: screen.status !== Image.Ready; anchors.centerIn: screen; text: L.t("Запускаю стіл…"); opacity: 0.6 }
            Rectangle {
                visible: d.hand && screen.status === Image.Ready
                anchors.centerIn: screen; width: screen.paintedWidth + 4; height: screen.paintedHeight + 4
                color: "transparent"; border { width: 2; color: d.cfg.color1 }
            }
            MouseArea {
                anchors.fill: screen
                enabled: d.hand
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                property int turned: 0
                // місце на картинці в частках: 0…1, поза нею null
                function spot(e) {
                    const x = (e.x - (width - screen.paintedWidth) / 2) / screen.paintedWidth, y = (e.y - (height - screen.paintedHeight) / 2) / screen.paintedHeight
                    return x >= 0 && x <= 1 && y >= 0 && y <= 1 ? { x: x, y: y } : null
                }
                onPressed: e => {
                    keys.forceActiveFocus()
                    const p = spot(e)
                    if (p) Ai.desk({ do: "click", x: p.x, y: p.y, button: e.button === Qt.RightButton ? "right" : e.button === Qt.MiddleButton ? "middle" : "left" })
                }
                onWheel: e => {
                    const p = spot(e)
                    turned += e.angleDelta.y
                    const n = Math.trunc(turned / 60)
                    if (p && n) { turned -= n * 60; Ai.desk({ do: "scroll", x: p.x, y: p.y, n: -n }) }
                }
            }
            Item {
                id: keys
                focus: true
                Keys.onPressed: e => {
                    if (!d.hand) return
                    e.accepted = true
                    const named = {}
                    named[Qt.Key_Return] = named[Qt.Key_Enter] = "Return"; named[Qt.Key_Backspace] = "BackSpace"; named[Qt.Key_Tab] = "Tab"; named[Qt.Key_Backtab] = "Tab"
                    named[Qt.Key_Escape] = "Escape"; named[Qt.Key_Delete] = "Delete"; named[Qt.Key_Home] = "Home"; named[Qt.Key_End] = "End"
                    named[Qt.Key_Left] = "Left"; named[Qt.Key_Right] = "Right"; named[Qt.Key_Up] = "Up"; named[Qt.Key_Down] = "Down"
                    named[Qt.Key_PageUp] = "Prior"; named[Qt.Key_PageDown] = "Next"
                    for (let i = 0; i < 12; i++) named[Qt.Key_F1 + i] = "F" + (i + 1)
                    const held = [], ctrl = e.modifiers & (Qt.ControlModifier | Qt.AltModifier)
                    if (e.modifiers & Qt.ControlModifier) held.push("CTRL")
                    if (e.modifiers & Qt.AltModifier) held.push("ALT")
                    if (e.modifiers & Qt.ShiftModifier) held.push("SHIFT")
                    // поєднання беремо за місцем клавіші, щоб Ctrl+C працював і в українській розкладці
                    const row = [[24, "qwertyuiop"], [38, "asdfghjkl"], [52, "zxcvbnm"], [10, "1234567890"]].find(r => e.nativeScanCode >= r[0] && e.nativeScanCode < r[0] + r[1].length)
                    if (named[e.key]) Ai.desk({ do: "key", key: named[e.key], mods: held })
                    else if (ctrl && row) Ai.desk({ do: "key", key: row[1][e.nativeScanCode - row[0]], mods: held })
                    else if (!ctrl && e.text >= " ") Ai.desk({ do: "text", text: e.text })
                }
            }
        }
    }
}
