import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import QtQuick
import qs.qml.core

// бічна шторка з фоновими програмами: підведи мишку до краю екрана
PanelWindow {
    id: tray
    property var cfg
    property color skin: "#000000"
    property var dock                         // з ним трей зливається краплею

    // відкривається кнопкою в доку і стоїть біля нього
    readonly property string pos: cfg.dockPos
    readonly property bool side: pos === "left" || pos === "right"
    readonly property int off: (pos === "top" ? 56 : 8) + (cfg.dockOn ? cfg.dockSize + 24 + cfg.dockGap : 0)
    readonly property bool linked: cfg.dockOn && dock.visible
    readonly property bool over: mine || dock.over
    property bool mine: false
    onOverChanged: { if (over) hide.stop(); else if (shown) hide.restart() }
    Binding { target: tray.dock; property: "hold"; value: panel.p > 0 }
    function soft(v) { const x = Math.max(0, Math.min(1, v)); return x * x * (3 - 2 * x) }
    function toggle() { if (shown) close(); else pinned = true }

    property bool hovering: false
    property bool pinned: false              // відкрита клавішею
    readonly property bool shown: hovering || pinned

    property var openItem: null              // програма, чиє меню відкрите
    property var menu: null                  // поточний рівень меню
    property bool menuOpen: false
    property int sel: -1                     // значок під курсором або стрілками
    property int entrySel: -1                // пункт меню
    readonly property var apps: SystemTray.items.values
    function toggleMenu(item) {
        if (menuOpen && openItem === item) { menuOpen = false; return }
        openItem = item; menu = item.menu; entrySel = -1; menuOpen = true
    }
    function activate(item) {
        if (item.onlyMenu) { if (item.hasMenu) toggleMenu(item) }
        else { item.activate(); close() }
    }
    function trigger(m) {
        if (!m || !m.enabled || m.isSeparator) return
        if (m.hasChildren) { menu = m; entrySel = -1 }
        else { m.triggered(); close() }
    }
    function back() {
        if (menu !== openItem?.menu) { menu = openItem.menu; entrySel = -1 }
        else menuOpen = false
    }
    function close() { pinned = false; hovering = false; menuOpen = false; sel = -1 }
    onPinnedChanged: if (pinned) panel.forceActiveFocus()
    onShownChanged: if (!shown) { menuOpen = false; sel = -1 }
    // програма закрилась, поки її меню було відкрите
    onAppsChanged: if (openItem && apps.indexOf(openItem) < 0) { menuOpen = false; openItem = null; menu = null }

    function key(e) {
        e.accepted = true
        if (e.key === Qt.Key_Escape) { if (menuOpen) back(); else close(); return }
        const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter
        if (menuOpen) {
            const list = opener.children.values
            const step = e.key === Qt.Key_Down ? 1 : e.key === Qt.Key_Up ? -1 : 0
            if (step) {
                let i = entrySel < 0 && step < 0 ? list.length : entrySel
                for (let n = 0; n < list.length; n++) {
                    i = (i + step + list.length) % list.length
                    if (!list[i].isSeparator && list[i].enabled) { entrySel = i; break }
                }
            } else if (e.key === Qt.Key_Left) back()
            else if (enter) trigger(list[entrySel])
            return
        }
        const d = e.key === Qt.Key_Right ? 1 : e.key === Qt.Key_Left ? -1 : e.key === Qt.Key_Down ? 4 : e.key === Qt.Key_Up ? -4 : 0
        if (d) sel = sel < 0 ? 0 : Math.max(0, Math.min(apps.length - 1, sel + d))
        else if (apps[sel] && enter) activate(apps[sel])
        else if (apps[sel]?.hasMenu && (e.key === Qt.Key_Space || e.key === Qt.Key_Menu)) toggleMenu(apps[sel])
    }

    // клавіатуру беремо лише коли відкрито клавішею
    WlrLayershell.keyboardFocus: pinned ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors { top: tray.pos !== "bottom"; bottom: tray.pos !== "top"; left: tray.pos !== "right"; right: tray.pos !== "left" }
    implicitWidth: 264 + off
    implicitHeight: 520 + off
    WlrLayershell.namespace: "driftline-dock"   // те саме розмиття, що й у доку
    exclusiveZone: Screens.over
    color: "transparent"
    mask: Region { item: hit }

    IpcHandler { target: "tray"; function toggle(): void { tray.toggle() } }
    QsMenuOpener { id: opener; menu: tray.menu }
    Timer { id: hide; interval: Math.min(200, tray.cfg.dockDelay); onTriggered: tray.close() }

    Item {
        id: hit
        readonly property int g: 16
        x: panel.x - (tray.pos === "left" ? g : 0); y: panel.y - (tray.pos === "top" ? g : 0)
        width: tray.shown ? panel.width + (tray.side ? g : 0) : 0
        height: tray.shown ? panel.height + (tray.side ? 0 : g) : 0
    }

    Item {
        anchors.fill: parent
        HoverHandler { onHoveredChanged: tray.mine = hovered }

        // водяна перемичка між доком і треєм
        Goo {
            id: goo
            visible: tray.linked && panel.p > 0
            readonly property real len: tray.dock.span
            readonly property real thick: tray.dock.thick
            readonly property real face: tray.dock.face
            island: tray.side
                ? Qt.rect(tray.pos === "left" ? face - thick : parent.width - face, panel.mid - len / 2, thick, len)
                : Qt.rect(parent.width / 2 - len / 2, tray.pos === "top" ? face - thick : parent.height - face, len, thick)
            islandRadius: tray.cfg.dockRadius
            drop: Qt.rect(panel.x, panel.y, panel.width, panel.height)
            dropRadius: panel.radius
            stick: 44 * tray.soft(panel.p / 0.35) * (1 - tray.soft((panel.p - 0.65) / 0.35))
            color: tray.dock.tone
        }

        Rectangle {
            id: panel
            // p: крапля виходить з доку (0 → 1) і повертається в нього
            property real p: tray.shown ? 1 : 0
            Behavior on p { NumberAnimation { duration: tray.shown ? 420 : 460; easing.type: Easing.InOutSine } }
            readonly property real rise: tray.soft(p / 0.85)
            readonly property real grow: tray.soft((p - 0.15) / 0.85)
            readonly property real fullH: col.height + Theme.pad * 2
            width: 30 + 234 * grow
            height: 30 + (fullH - 30) * grow
            // відстань від краю екрана: старт усередині доку, кінець на 14 px вище
            readonly property real dist: tray.linked ? tray.dock.face - 36 + 50 * rise : tray.off * rise
            // середина доку вздовж краю (постійний док збоку стоїть нижче острова)
            readonly property real mid: parent.height / 2 + (tray.cfg.dockAlways ? 25 : 0)
            // виходить навпроти кнопки трею
            readonly property real button: tray.linked ? tray.dock.buttonAt : 0
            x: tray.pos === "left" ? dist : tray.pos === "right" ? parent.width - dist - width
               : Math.max(8, Math.min(parent.width - width - 8, parent.width / 2 + button - width / 2))
            y: tray.side ? Math.max(8, Math.min(parent.height - height - 8, mid + button - height / 2))
               : tray.pos === "top" ? dist : parent.height - dist - height
            radius: Math.min(Theme.rPanel, width / 2, height / 2)
            color: tray.linked ? "transparent" : tray.skin
            visible: p > 0; clip: true
            focus: true
            Keys.onPressed: e => tray.key(e)

            Column {
                id: col
                x: (parent.width - width) / 2; y: Theme.pad; width: 264 - Theme.pad * 2
                opacity: tray.soft((panel.p - 0.55) / 0.45)
                spacing: Theme.gap

                // назва значка під курсором
                T {
                    width: parent.width; leftPadding: 4; font { pixelSize: 12; bold: true } opacity: 0.65
                    readonly property var cur: tray.menuOpen ? tray.openItem : tray.apps[tray.sel]
                    text: cur ? cur.title || cur.tooltipTitle || cur.id : tray.apps.length ? L.t("Фонові програми") : L.t("Зараз нічого немає")
                }

                Grid {
                    columns: 4; spacing: Theme.gap
                    Repeater {
                        model: SystemTray.items
                        Rectangle {
                            id: cell
                            required property var modelData
                            required property int index
                            readonly property bool picked: tray.sel === index
                            readonly property bool open: tray.menuOpen && tray.openItem === modelData
                            width: (col.width - Theme.gap * 3) / 4; height: width; radius: Theme.rItem
                            color: open ? Qt.alpha(tray.cfg.color1, 0.3) : picked ? Qt.alpha(tray.cfg.color1, 0.18) : Theme.fade(0.06)
                            Behavior on color { ColorAnimation { duration: Theme.fast } }
                            IconImage {
                                anchors.centerIn: parent; implicitSize: 24; source: cell.modelData.icon
                                scale: cellArea.pressed ? 0.9 : cell.picked ? 1.15 : 1
                                Behavior on scale { NumberAnimation { duration: Theme.mid; easing.type: Easing.OutCubic } }
                            }
                            MouseArea {
                                id: cellArea; anchors.fill: parent; hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onEntered: tray.sel = cell.index
                                onClicked: e => {
                                    if (e.button === Qt.MiddleButton) cell.modelData.secondaryActivate()
                                    else if (e.button === Qt.RightButton) { if (cell.modelData.hasMenu) tray.toggleMenu(cell.modelData) }
                                    else tray.activate(cell.modelData)
                                }
                            }
                        }
                    }
                }

                // меню: fade + scale + зсув, і при відкритті, і при закритті
                Item {
                    id: drop
                    property real k: tray.menuOpen ? 1 : 0
                    Behavior on k { NumberAnimation { duration: Theme.mid; easing.type: Easing.OutCubic } }
                    onKChanged: if (k === 0 && !tray.menuOpen) { tray.openItem = null; tray.menu = null }
                    width: parent.width; height: Math.min(280, entries.height) * k
                    visible: k > 0; clip: true

                    Flickable {
                        id: flick
                        width: parent.width; height: Math.min(280, entries.height)
                        contentHeight: entries.height; boundsBehavior: Flickable.StopAtBounds
                        opacity: drop.k; scale: 0.95 + 0.05 * drop.k; y: -8 * (1 - drop.k)
                        transformOrigin: Item.Top

                        Column {
                            id: entries
                            width: flick.width
                            Rectangle {
                                visible: tray.menu !== tray.openItem?.menu
                                width: parent.width; height: 32; radius: 8; color: Theme.fade(backArea.containsMouse ? 0.12 : 0)
                                T { x: 10; anchors.verticalCenter: parent.verticalCenter; text: L.t("‹  Назад"); opacity: 0.7 }
                                MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; onClicked: tray.back() }
                            }
                            Repeater {
                                model: opener.children
                                Item {
                                    id: entry
                                    required property var modelData
                                    required property int index
                                    readonly property bool picked: tray.entrySel === index
                                    onPickedChanged: if (picked) flick.contentY = Math.max(0, Math.min(y, Math.max(flick.contentY, y + height - flick.height)))
                                    width: entries.width; height: modelData.isSeparator ? 9 : 32
                                    Rectangle { visible: entry.modelData.isSeparator; x: 8; y: 4; width: parent.width - 16; height: 1; color: Theme.fade(0.12) }
                                    Rectangle {
                                        anchors.fill: parent; radius: 8; visible: !entry.modelData.isSeparator
                                        color: entry.picked ? Qt.alpha(tray.cfg.color1, 0.18) : Theme.fade(0)
                                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                                        opacity: entry.modelData.enabled ? 1 : 0.4
                                        IconImage { id: ico; x: 8; anchors.verticalCenter: parent.verticalCenter; implicitSize: 16; source: entry.modelData.icon; visible: entry.modelData.icon !== "" }
                                        T {
                                            x: ico.visible ? 32 : 10; width: parent.width - x - 24; anchors.verticalCenter: parent.verticalCenter
                                            text: (entry.modelData.checkState === Qt.Checked ? "✓  " : "") + entry.modelData.text
                                        }
                                        T { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; visible: entry.modelData.hasChildren; text: "›"; opacity: 0.6 }
                                        MouseArea {
                                            anchors.fill: parent; hoverEnabled: true
                                            onEntered: tray.entrySel = entry.index
                                            onClicked: tray.trigger(entry.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
