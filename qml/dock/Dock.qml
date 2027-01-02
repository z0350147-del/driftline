import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick.Effects
import QtQuick
import qs.qml.core

// док: налаштовується в Налаштуваннях, сторінка «Док»
PanelWindow {
    id: dock
    property var cfg
    property bool wait: false       // чекає кінця заставки
    property int under: 46          // де закінчується острів: розгорнутий він вищий
    property bool near: false       // курсор на острові: дорогою до доку згори він не ховається
    property bool second: false     // на іншому моніторі: без фонових програм, їхня шторка одна
    readonly property bool tray: cfg.dockTray && !second
    property color skin: "#000000"
    signal settingsRequested()
    signal trayRequested()

    readonly property string pos: cfg.dockPos
    readonly property bool vertical: pos === "left" || pos === "right"
    readonly property bool top: pos === "top"
    // зверху док стає під островом
    readonly property bool sunk: top && !cfg.dockAlways
    // поки док видно, він може лише опускатися: інакше тікав би з-під курсора, коли острів згортається
    property int low: 50
    function settle() { const w = Math.max(50, under + 4); if (!shown) low = w; else if (w > low) low = w }
    onUnderChanged: settle()
    onShownChanged: if (shown) settle(); else raise.restart()
    Timer { id: raise; interval: 500; onTriggered: if (!dock.shown) dock.low = 50 }
    property real floor: low
    Behavior on floor { enabled: dock.shown; NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } }
    readonly property real gap: (sunk ? floor : 0) + cfg.dockGap
    readonly property int icon: cfg.dockSize
    readonly property int slot: icon + cfg.dockSpacing
    readonly property int extraSlot: tray ? 1 : 0
    readonly property int thick: icon + 18
    readonly property int count: items.count
    readonly property int len: (count + extraSlot) * slot + 16 + sep

    DockLib { id: lib }
    readonly property int pinnedCount: { DesktopEntries.applications.values; return lib.pinned(cfg.dockApps).length }
    readonly property int sep: pinnedCount > 0 && count > pinnedCount ? 13 : 0
    function sepBefore(i) { return i >= pinnedCount ? sep : 0 }
    ListModel { id: items }

    function windowKey(t) { return lib.keyOf(t.appId) }
    readonly property var keys: {
        DesktopEntries.applications.values    // перерахувати, коли список довантажиться
        const out = lib.pinned(cfg.dockApps)
        if (cfg.dockShowRunning) for (const t of ToplevelManager.toplevels.values) {
            const k = windowKey(t)
            if (k && out.indexOf(k) < 0) out.push(k)
        }
        return out
    }
    onKeysChanged: lib.sync(items, keys)
    Component.onCompleted: { lib.sync(items, keys); applyBlur() }

    property bool hovering: false
    property string menuKey: ""               // для якої програми меню (лишається, поки воно гасне)
    property bool menuOpen: false
    property real menuAt: 0
    property bool confirmKill: false
    readonly property var menuEntry: menuKey ? lib.entryFor(menuKey) : null
    readonly property var menuWins: ToplevelManager.toplevels.values.filter(t => windowKey(t) === menuKey)
    function openMenu(key, at) { Wm.refreshToplevels(); confirmKill = false; menuKey = key; menuAt = at; menuOpen = true }
    function act(id) {
        const e = menuEntry, wins = menuWins
        if (id === "open") { if (wins.length) wins[0].activate(); else Screens.open(e) }
        else if (id === "new") {
            const a = Array.from(e?.actions ?? []).find(x => /new.?window/i.test(x.id))
            Screens.open(a ?? e)
        }
        else if (id === "close") wins.forEach(t => t.close())
        else if (id === "settings") settingsRequested()
        else if (id === "kill") {
            if (!confirmKill) { confirmKill = true; return }
            const pids = Wm.toplevels.values.filter(h => wins.indexOf(h.wayland) >= 0).map(h => String(h.lastIpcObject?.pid ?? "")).filter(p => Number(p) > 1)
            // піднімаємось до головного процесу програми, тоді завершуємо його з усіма дочірніми
            const sh = 'cls=$(echo "$1" | tr A-Z a-z); shift; tree() { for c in $(pgrep -P "$1"); do tree "$c"; done; echo "$1"; }; all=""; for p in "$@"; do while :; do q=$(ps -o ppid= -p "$p" | tr -d " "); [ "${q:-1}" -gt 1 ] || break; n=$(cat /proc/$q/comm); [ "$n" = "$(cat /proc/$p/comm)" ] || [ "$n" = "$cls" ] || break; p=$q; done; all="$all $(tree $p)"; done; kill $all 2>/dev/null; sleep 2; kill -9 $all 2>/dev/null'
            if (pids.length) Quickshell.execDetached(["sh", "-c", sh, "sh", wins[0].appId].concat(pids))
        }
        menuOpen = false
    }
    property bool hold: false                  // трей відкритий: док не ховається
    readonly property bool shown: cfg.dockAlways || hovering || hold || menuOpen
    // для трею: де внутрішній край доку, чи на ньому курсор, його колір
    readonly property real face: (thick + gap) * body.k + (top && cfg.dockAlways ? 50 : 0)
    readonly property bool over: mouse.hovered
    readonly property color tone: body.color
    // справжня довжина доку (зі збільшенням) і центр кнопки трею від його середини
    readonly property real span: baseLen + extra
    readonly property real buttonAt: tray ? span / 2 - 8 - slot / 2 : 0

    // поява й зникнення всього доку
    property real appear: !wait && cfg.dockOn && count + extraSlot > 0 ? 1 : 0
    Behavior on appear { NumberAnimation { duration: 420 * Load.k; easing.type: Easing.OutCubic } }
    visible: appear > 0.001

    // збільшення як у macOS: сусідні значки розсуваються
    property real lastAlong: 0
    property real zoomOn: shown && mouse.hovered ? 1 : 0
    Behavior on zoomOn { NumberAnimation { duration: 180 * Load.k; easing.type: Easing.OutCubic } }
    function nearAt(i) {
        const c = ((vertical ? height : width) - (count + extraSlot) * slot - sep) / 2 + (i + 0.5) * slot + sepBefore(i)
        const d = Math.abs(lastAlong - c) / (slot * 2)
        return d < 1 ? zoomOn * (1 + Math.cos(Math.PI * d)) / 2 : 0
    }
    function extraBefore(n) {
        let sum = 0
        for (let i = 0; i < n; i++) sum += icon * cfg.dockZoom * nearAt(i)
        return sum
    }
    readonly property real extra: extraBefore(count)
    property real baseLen: len
    Behavior on baseLen { NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }

    // розмиття фону: правило Hyprland, створюється і вмикається на льоту
    WlrLayershell.namespace: "driftline-dock"
    function applyBlur() {
        if (!Wm.hypr) return
        const on = cfg.dockBlur ? "true" : "false"
        blur.command = ["hyprctl", "eval", "if not driftline_dock_blur then driftline_dock_blur = hl.layer_rule({ name = 'driftline-dock-blur', match = { namespace = 'driftline-dock' }, blur = true, ignore_alpha = 0.28 }) end driftline_dock_blur:set_enabled(" + on + ")"]
        blur.running = true
    }
    Process { id: blur }
    readonly property bool wantBlur: cfg.dockBlur
    onWantBlurChanged: applyBlur()
    Connections { target: Wm; function onReloaded() { dock.applyBlur() } }
    anchors { top: dock.top; bottom: dock.pos === "bottom"; left: dock.pos === "left"; right: dock.pos === "right" }
    implicitWidth: vertical ? thick + 260 : Math.max(len + 300, 560)
    implicitHeight: vertical ? len + 260 : thick + (sunk ? 290 : 0) + cfg.dockGap + 250
    // схований док стоїть від самого краю, не зважаючи на місце острова: інакше смужка, що ловить мишку, опинилась би під ним
    exclusiveZone: cfg.dockAlways ? thick + cfg.dockGap + 2 : Screens.over
    color: "transparent"
    // поки док схований, мишку ловить лише смужка 3 px біля краю
    mask: Region { item: hit; Region { item: edge } Region { item: menuHit } }

    // клік деінде (стіл, вікно) закриває меню. Поза Hyprland його ловить прозоре вікно під панеллю
    WlrLayershell.layer: !Wm.hypr && menuOpen ? WlrLayer.Overlay : WlrLayer.Top
    Loader { active: !Wm.hypr && dock.menuOpen; sourceComponent: Veil { screen: dock.screen; onHit: dock.menuOpen = false } }
    HyprlandFocusGrab { windows: [dock]; active: Wm.hypr && dock.menuOpen; onCleared: dock.menuOpen = false }

    Timer { id: show; interval: 90; onTriggered: dock.hovering = true }
    Timer { id: hide; interval: dock.cfg.dockDelay; onTriggered: dock.hovering = false }

    Item {
        id: hit
        readonly property int depth: dock.shown ? dock.thick + (dock.top ? 12 : dock.cfg.dockGap + 6) : 3
        width: dock.vertical ? depth : dock.len + dock.extra + 8
        height: dock.vertical ? dock.len + dock.extra + 8 : depth
        x: dock.pos === "left" ? 0 : dock.pos === "right" ? parent.width - width : (parent.width - width) / 2
        y: dock.vertical ? (parent.height - height) / 2 : dock.top ? (dock.shown ? dock.gap - 6 : 0) : parent.height - height
    }
    // верхня смужка лишається біля краю, поки курсор іде повз острів
    Item { id: edge; width: dock.top ? Math.max(hit.width, 560) : 0; height: dock.top ? 3 : 0; x: (parent.width - width) / 2 }

    onNearChanged: if (top && !cfg.dockAlways) { if (near) hide.stop(); else if (!mouse.hovered) { show.stop(); hide.restart() } }

    Item {
        anchors.fill: parent
        HoverHandler {
            id: mouse
            onHoveredChanged: {
                if (hovered) { hide.stop(); show.restart() }
                else if (!(dock.top && dock.near)) { show.stop(); hide.restart() }
            }
        }
        readonly property real along: dock.vertical ? mouse.point.position.y : mouse.point.position.x
        onAlongChanged: if (mouse.hovered) dock.lastAlong = along

        Item {
            id: menuBox
            z: 10
            property real k: dock.menuOpen ? 1 : 0
            Behavior on k { NumberAnimation { duration: Theme.mid; easing.type: Easing.OutCubic } }
            width: 236; height: list.height + 28
            focus: dock.menuOpen
            Keys.onEscapePressed: dock.menuOpen = false
            // уже відкрите меню переїжджає до іншої іконки, а не стрибає
            Behavior on x { enabled: menuBox.k > 0.9; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: menuBox.k > 0.9; NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            readonly property real along: dock.vertical ? dock.menuAt - height / 2 : dock.menuAt - width / 2
            x: dock.pos === "left" ? body.x + body.width : dock.pos === "right" ? body.x - width
               : Math.max(0, Math.min(parent.width - width, along))
            y: dock.vertical ? Math.max(0, Math.min(parent.height - height, along)) : dock.top ? body.y + body.height : body.y - height
            Rectangle {
                anchors.centerIn: parent; width: 220; height: list.height + 12; radius: Theme.rItem
                color: dock.skin; opacity: menuBox.k; scale: 0.95 + 0.05 * menuBox.k
                visible: menuBox.k > 0.01
                Column {
                    id: list
                    x: 6; y: 6; width: 208
                    Repeater {
                        model: [["open", L.t("Відкрити"), true], ["new", L.t("Ще одне вікно"), dock.menuWins.length > 0], ["close", L.t("Закрити"), dock.menuWins.length > 0],
                                ["kill", dock.confirmKill ? L.t("Натисни ще раз") : L.t("Завершити всі процеси"), dock.menuWins.length > 0], ["settings", L.t("Налаштування панелі програм"), true]].filter(m => m[2])
                        Rectangle {
                            required property var modelData
                            width: 208; height: 30; radius: 8
                            color: row.containsMouse && modelData[2] ? Qt.alpha(dock.cfg.color1, 0.22) : Theme.fade(0)
                            T { x: 10; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; opacity: parent.modelData[2] ? 1 : 0.4
                                color: parent.modelData[0] === "kill" ? "#ff6b61" : Theme.text }
                            MouseArea { id: row; anchors.fill: parent; hoverEnabled: true; enabled: parent.modelData[2]; onClicked: dock.act(parent.modelData[0]) }
                        }
                    }
                }
            }
        }

        Item {
            id: menuHit
            x: menuBox.x; y: menuBox.y
            width: dock.menuOpen ? menuBox.width : 0; height: dock.menuOpen ? menuBox.height : 0
        }

        RectangularShadow {
            anchors.fill: body
            radius: body.radius; blur: 18; offset.y: 4
            color: Qt.rgba(0, 0, 0, 0.25)
            opacity: body.opacity; visible: body.visible && dock.cfg.dockShadow
        }

        Rectangle {
            id: body
            property real slide: dock.shown ? 1 : 0
            Behavior on slide { NumberAnimation { duration: dock.shown ? 420 : 240; easing.type: dock.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.1 } }
            readonly property real k: slide * dock.appear
            width: dock.vertical ? dock.thick : dock.baseLen + dock.extra
            height: dock.vertical ? dock.baseLen + dock.extra : dock.thick
            x: dock.pos === "left" ? -width + (width + dock.gap) * k : dock.pos === "right" ? parent.width - (width + dock.gap) * k : (parent.width - width) / 2
            y: dock.vertical ? (parent.height - height) / 2 : dock.top ? -height + (height + dock.gap) * k : parent.height - (height + dock.gap) * k
            scale: 0.92 + 0.08 * Math.min(1, k)
            radius: dock.cfg.dockRadius
            color: Qt.rgba(dock.skin.r, dock.skin.g, dock.skin.b, dock.skin.a * dock.cfg.dockOpacity)
            opacity: Math.max(0, Math.min(1, k * 2)); visible: k > 0.01
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: dock.settingsRequested() }

            // лінія між закріпленими та просто відкритими
            Rectangle {
                readonly property real at: 8 + dock.pinnedCount * dock.slot + dock.extraBefore(dock.pinnedCount) + 6
                visible: dock.sep > 0
                width: dock.vertical ? dock.icon : 2; height: dock.vertical ? 2 : dock.icon; radius: 1
                x: dock.vertical ? (parent.width - width) / 2 : at
                y: dock.vertical ? at : (parent.height - height) / 2
                color: Theme.fade(0.25)
            }

            // трей: фонові програми
            Item {
                visible: dock.tray
                readonly property real offset: 8 + dock.count * dock.slot + dock.extra + dock.sep
                x: dock.vertical ? 0 : offset
                y: dock.vertical ? offset : 0
                width: dock.vertical ? dock.thick : dock.slot
                height: dock.vertical ? dock.slot : dock.thick
                Rectangle {
                    anchors.centerIn: parent; width: dock.icon; height: width; radius: Theme.rItem
                    color: trayArea.containsMouse ? Qt.alpha(dock.cfg.color1, 0.3) : Theme.fade(0.08)
                    scale: trayArea.pressed ? 0.9 : 1
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Grid {
                        anchors.centerIn: parent; columns: 2; spacing: 4
                        Repeater { model: 4; Rectangle { width: 6; height: 6; radius: 2; color: Theme.text } }
                    }
                }
                Rectangle {
                    width: trayTip.implicitWidth + 16; height: 20; radius: 10; color: dock.skin
                    x: dock.pos === "left" ? parent.width + 12 : dock.pos === "right" ? -width - 12 : (parent.width - width) / 2
                    y: dock.vertical ? (parent.height - height) / 2 : dock.top ? parent.height + 12 : -height - 12
                    visible: trayArea.containsMouse
                    T { id: trayTip; anchors.centerIn: parent; text: L.t("Фонові програми"); font.pixelSize: 10 }
                }
                MouseArea { id: trayArea; anchors.fill: parent; hoverEnabled: true; onClicked: { dock.menuOpen = false; dock.trayRequested() } }
            }

            Repeater {
                model: items
                Item {
                    id: app
                    required property string key
                    required property int index
                    readonly property var entry: lib.entryFor(key)
                    readonly property var wins: ToplevelManager.toplevels.values.filter(t => dock.windowKey(t) === key)
                    readonly property bool active: wins.some(t => t.activated)
                    readonly property real near: dock.nearAt(index)
                    readonly property real grow: dock.icon * dock.cfg.dockZoom * near
                    readonly property real offset: 8 + index * dock.slot + dock.extraBefore(index) + dock.sepBefore(index)

                    x: dock.vertical ? 0 : offset
                    y: dock.vertical ? offset : 0
                    width: dock.vertical ? dock.thick : dock.slot + grow
                    height: dock.vertical ? dock.slot + grow : dock.thick
                    // поява нової іконки
                    NumberAnimation on opacity { from: 0; to: 1; duration: 220 }

                    Image {
                        id: img
                        anchors.centerIn: parent
                        width: dock.icon; height: dock.icon; sourceSize: Qt.size(128, 128)
                        source: Quickshell.iconPath(app.entry?.icon ?? app.key, "application-x-executable")
                        transformOrigin: dock.top ? Item.Top : dock.pos === "left" ? Item.Left : dock.pos === "right" ? Item.Right : Item.Bottom
                        scale: (1 + dock.cfg.dockZoom * app.near) * (click.pressed ? 0.88 : 1)
                        transform: Translate { id: lift }
                    }
                    SequentialAnimation {
                        id: jump
                        loops: 2
                        NumberAnimation { target: lift; property: dock.vertical ? "x" : "y"; to: dock.pos === "left" || dock.top ? 9 : -9; duration: 180; easing.type: Easing.OutQuad }
                        NumberAnimation { target: lift; property: dock.vertical ? "x" : "y"; to: 0; duration: 320; easing.type: Easing.OutBounce }
                    }
                    // крапка під запущеною, смужка під активною
                    Rectangle {
                        readonly property int long_: !dock.cfg.dockDots || app.wins.length === 0 ? 0 : app.active ? 12 : 4
                        width: dock.vertical ? 4 : long_
                        height: dock.vertical ? long_ : 4
                        visible: long_ > 0; radius: 2; color: dock.cfg.color1
                        x: dock.pos === "left" ? 2 : dock.pos === "right" ? parent.width - 6 : (parent.width - width) / 2
                        y: dock.vertical ? (parent.height - height) / 2 : dock.top ? 2 : parent.height - 6
                        Behavior on width { NumberAnimation { duration: 220 * Load.k } }
                        Behavior on height { NumberAnimation { duration: 220 * Load.k } }
                    }
                    Rectangle {
                        width: Math.min(160, tip.implicitWidth + 16); height: 20; radius: 10; color: dock.skin
                        x: dock.pos === "left" ? parent.width + 12 : dock.pos === "right" ? -width - 12 : (parent.width - width) / 2
                        y: dock.vertical ? (parent.height - height) / 2 : dock.top ? parent.height + 12 : -height - 12
                        opacity: dock.cfg.dockTips && click.containsMouse && !dock.menuOpen ? 1 : 0; visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        T { id: tip; anchors.centerIn: parent; width: Math.min(implicitWidth, 144); text: app.entry?.name ?? app.key; font.pixelSize: 10 }
                    }
                    // лівий: запустити або перейти (ще клік: наступне вікно); середній: нове вікно; правий: налаштування
                    MouseArea {
                        id: click
                        anchors.fill: parent; hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        onClicked: e => {
                            if (e.button === Qt.RightButton) {
                                const p = app.mapToItem(null, app.width / 2, app.height / 2)
                                dock.openMenu(app.key, dock.vertical ? p.y : p.x); return
                            }
                            dock.menuOpen = false
                            if (app.wins.length && e.button === Qt.LeftButton) {
                                const i = app.wins.findIndex(t => t.activated)
                                app.wins[(i + 1) % app.wins.length].activate()
                            } else if (app.entry) { if (dock.cfg.dockBounce) jump.restart(); Screens.open(app.entry) }
                        }
                    }
                }
            }
        }
    }
}
