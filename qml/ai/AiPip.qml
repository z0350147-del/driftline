import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs.qml.core
import qs.qml.ai

// віконце поверх програм: видно, що ШІ робить на своєму столі. Біля боків липне й тягнеться, посередині лишається, де відпустили
PanelWindow {
    id: w
    property var cfg
    readonly property var desk: Hyprland.workspaces.values.find(s => s.id === Ai.space) ?? null
    readonly property var mon: desk?.monitor ?? null
    // розмір стола в точках Hyprland
    readonly property bool turned: (mon?.lastIpcObject?.transform ?? 0) % 2 === 1
    readonly property real deskW: mon ? (turned ? mon.height : mon.width) / mon.scale : 1920
    readonly property real deskH: mon ? (turned ? mon.width : mon.height) / mon.scale : 1080
    // на самому столі ШІ віконце зайве
    readonly property bool want: Ai.pip && Ai.space > 0 && Hyprland.focusedWorkspace?.id !== Ai.space
    property bool up: false
    visible: up
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "driftline-aipip"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: card }
    color: "transparent"

    readonly property real gap: 12
    readonly property real reach: 130            // звідси бік починає тягнути до себе
    property int size: 720                       // збережена ширина
    signal resized(int v)
    property real cw: size                       // колесо миші над віконцем міняє розмір
    readonly property real ch: Math.round((cw - 12) * deskH / deskW) + 12
    property real px: gap                        // де стоїть картка
    property real py: -1
    property real shift: 0                       // 0: на місці, інакше заїхала за край
    property real pullL: 0                       // на скільки витягнулась до боку
    property real pullR: 0
    property bool held: false

    function away() { return px + cw / 2 < width / 2 ? -(px + cw + 40) : width - px + 40 }
    property bool fresh: true                    // щойно ввімкнене: виїжджає зліва
    Connections { target: Ai; function onPipChanged() { if (!Ai.pip) w.fresh = true } }
    onWantChanged: {
        if (want) {
            hide.stop()
            if (!up) {
                screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
                glide.enabled = false
                if (fresh) { px = gap; py = -1; fresh = false }
                shift = width > cw ? away() : -(px + cw + 40)
                glide.enabled = true
                up = true
            }
            Qt.callLater(() => {
                if (w.width > w.cw) w.px = Math.min(w.px, w.width - w.cw - w.gap)
                w.shift = 0
            })
        } else if (up) { shift = away(); hide.restart() }
    }
    Timer { id: hide; interval: 450; onTriggered: w.up = false }
    // розміри вікон і курсор ШІ беремо в Hyprland лише поки віконце видно
    Timer { interval: 300; repeat: true; triggeredOnStart: true; running: w.up; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshMonitors(); state.running = true } }
    property var ai: null
    Process {
        id: state
        command: ["hyprctl", "driftai", "status", "watch"] // поки питаємо, стіл ШІ малює з повною частотою
        stdout: StdioCollector { onStreamFinished: { try { w.ai = JSON.parse(text) } catch (e) { w.ai = null } } }
    }

    Rectangle {
        id: card
        readonly property real free: Math.max(w.gap, w.height - w.ch - w.gap)
        readonly property real squeeze: Math.max(-12, w.pullL + w.pullR) * 0.35
        x: w.px + drift - w.pullL
        y: Math.max(w.gap, Math.min(free, w.py < 0 ? (w.height - w.ch) / 2 : w.py)) + squeeze / 2
        width: w.cw + w.pullL + w.pullR
        height: w.ch - squeeze
        radius: 20; color: Theme.bg; border { width: 1; color: Theme.fade(0.16) }
        property real drift: w.shift
        Behavior on drift { id: glide; SpringAnimation { spring: 3.2; damping: 0.32; epsilon: 0.25 } }

        MouseArea {
            id: drag
            anchors.fill: parent; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property point grab
            onPressed: e => {
                const m = mapToItem(null, e.x, e.y)
                grab = Qt.point(m.x - w.px, m.y - card.y)
                w.held = true
            }
            onPositionChanged: e => {
                if (!pressed) return
                const m = mapToItem(null, e.x, e.y)
                const x = Math.max(w.gap, Math.min(w.width - w.cw - w.gap, m.x - grab.x))
                w.px = x; w.py = m.y - grab.y
                const left = x - w.gap, right = w.width - w.cw - w.gap - x
                const pull = d => d < w.reach ? Math.min(d, d * (1 - d / w.reach) * 1.6) : 0
                w.pullL = pull(left); w.pullR = pull(right)
            }
            function drop() {
                if (!w.held) return
                const left = w.px - w.gap, right = w.width - w.cw - w.gap - w.px
                // біля боку: доїжджає до нього й пружинить; посередині не рухається
                const side = left < w.reach && left <= right ? -1 : right < w.reach ? 1 : 0
                if (side < 0) w.pullL = Math.max(w.pullL, 36)
                if (side > 0) w.pullR = Math.max(w.pullR, 36)
                w.py = Math.max(w.gap, Math.min(card.free, w.py))
                w.held = false
                if (side) w.px = side < 0 ? w.gap : w.width - w.cw - w.gap
                w.pullL = 0; w.pullR = 0
            }
            onWheel: e => {
                if (w.held) return
                const next = Math.max(320, Math.min(960, w.width - 2 * w.gap, w.cw + e.angleDelta.y / 3))
                // притиснуте до правого боку росте вліво
                const right = w.px + w.cw / 2 > w.width / 2
                const x = Math.max(w.gap, Math.min(w.width - next - w.gap, right ? w.px + w.cw - next : w.px))
                w.cw = next; w.px = x
                keep.restart()
            }
            onReleased: drop()
            onCanceled: drop()
        }

        Timer { id: keep; interval: 600; onTriggered: w.resized(Math.round(w.cw)) }

        ClippingRectangle {
            id: view
            anchors { fill: parent; margins: 6 }
            radius: 14; color: "#141019"
            Image {
                anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900
                source: w.up && w.cfg.wallpaper ? "file://" + encodeURI(w.cfg.wallpaper) : ""
            }
            // стіл збирається в подвоєному розмірі віконця й зменшується рівно вдвічі: текст не сиплеться й не милиться
            // (mipmap давав мило). Заодно тягнеться разом із карткою, бо самі ScreencopyView тримають пропорції
            Item {
                id: stage
                width: w.deskW; height: w.deskH
                layer.enabled: true; layer.smooth: true
                layer.textureSize: Qt.size(Math.min(w.deskW, w.cw - 12) * 2, Math.min(w.deskH, w.ch - 12) * 2)
                transform: Scale { xScale: view.width / stage.width; yScale: view.height / stage.height }
                Repeater {
                    model: w.up && w.desk ? w.desk.toplevels.values : []
                    ScreencopyView {
                        id: shot
                        required property var modelData
                        readonly property var ipc: modelData.lastIpcObject
                        visible: !!w.mon && !!ipc?.at && ipc.mapped !== false && ipc.hidden !== true
                        x: visible ? ipc.at[0] - w.mon.x : 0
                        y: visible ? ipc.at[1] - w.mon.y : 0
                        width: visible ? ipc.size[0] : 0
                        height: visible ? ipc.size[1] : 0
                        // на весь екран понад усіма, плаваючі понад плиткою, новіші понад старішими
                        z: visible ? (ipc.fullscreen ? 3000 : ipc.floating ? 2000 : 1000) - (ipc.focusHistoryID ?? 0) : 0
                        captureSource: modelData.wayland
                        live: true
                        // сторож. Hyprland інколи відмовляє в кадрі (а stopped() Quickshell при цьому не шле), і live
                        // тримається лише на перемальовуванні: обірвавшись, сам не відновиться, картинка застигає
                        Timer {
                            interval: 700; repeat: true; running: w.up && shot.visible
                            onTriggered: {
                                if (shot.hasContent) shot.captureFrame() // нічого не робить, якщо кадр уже замовлено
                                else { shot.captureSource = null; shot.captureSource = Qt.binding(() => shot.modelData.wayland) }
                            }
                        }
                    }
                }
            }
            AiArrow {
                cfg: w.cfg; named: false; size: 0.7
                visible: !!w.ai?.ws && !!w.mon
                x: visible && w.mon ? (w.ai.x - w.mon.x) * view.width / w.deskW : 0
                y: visible && w.mon ? (w.ai.y - w.mon.y) * view.height / w.deskH : 0
                Behavior on x { NumberAnimation { duration: 280 * Load.k; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 280 * Load.k; easing.type: Easing.OutCubic } }
            }
        }

        Rectangle {
            x: 14; y: 14; width: name.implicitWidth + 18; height: 22; radius: 11; color: "#b3000000"
            T { id: name; anchors.centerIn: parent; text: L.t("Стіл ШІ") + " · " + Ai.space; color: "#ffffff"; font { pixelSize: 11; bold: true } }
        }
        Rectangle {
            anchors { right: parent.right; top: parent.top; margins: 12 }
            width: 26; height: 26; radius: 13
            color: close.containsMouse ? "#e0574f" : "#b3000000"
            Behavior on color { ColorAnimation { duration: 140 } }
            scale: close.pressed ? 0.88 : 1
            Icon { anchors.centerIn: parent; width: 14; height: 14; name: "plus"; tint: "#ffffff"; rotation: 45 }
            MouseArea { id: close; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); Ai.pip = false } }
        }
    }
    // пружина витягнутого боку: лише коли відпустили, під пальцем — без затримки
    Behavior on pullL { enabled: !w.held; SpringAnimation { spring: 4.5; damping: 0.22; epsilon: 0.25 } }
    Behavior on pullR { enabled: !w.held; SpringAnimation { spring: 4.5; damping: 0.22; epsilon: 0.25 } }
    Behavior on px { enabled: !w.held && w.up; SpringAnimation { spring: 3.5; damping: 0.3; epsilon: 0.25 } }
}
