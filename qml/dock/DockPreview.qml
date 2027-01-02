import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// живий док у налаштуваннях: тягни іконки, щоб переставити; витягни за межі, щоб прибрати
ClippingRectangle {
    id: p
    property var cfg
    signal changed(string key, var value)
    radius: 24; color: "#141019"

    readonly property string pos: cfg.dockPos
    readonly property bool vertical: pos === "left" || pos === "right"
    readonly property int slot: cfg.dockSize + cfg.dockSpacing
    readonly property int thick: cfg.dockSize + 18
    readonly property int len: Math.max(1, items.count) * slot + 16
    property bool dragging: false

    DockLib { id: lib }
    ListModel { id: items }
    readonly property var keys: { DesktopEntries.applications.values; return lib.pinned(cfg.dockApps) }
    onKeysChanged: if (!dragging) lib.sync(items, keys)
    Component.onCompleted: lib.sync(items, keys)

    Image {
        anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900
        source: p.cfg.wallpaper ? "file://" + encodeURI(p.cfg.wallpaper) : ""
        opacity: 0.75
    }
    Text {
        x: p.pos === "left" ? p.width - width - 12 : 12; y: p.pos === "top" ? p.height - 24 : 10; color: "#ffffff"; font.pixelSize: 11
        style: Text.Outline; styleColor: "#80000000"
        text: !p.cfg.dockOn ? L.t("Панель програм вимкнено") : L.t("Тягни іконки, щоб переставити. Витягни з панелі, щоб прибрати")
    }

    // угорі панель стоїть під островом
    Rectangle { visible: p.pos === "top"; anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: 110; height: 22; radius: 11; color: Theme.skin(p.cfg.islandColor, p.cfg.color1); T { anchors.centerIn: parent; text: "12:45"; font { pixelSize: 11; bold: true } } }

    Rectangle {
        id: body
        readonly property int gap: p.cfg.dockGap
        width: p.vertical ? p.thick : p.len
        height: p.vertical ? p.len : p.thick
        // якщо іконок багато, прев'ю зменшується, щоб усе влізло
        scale: Math.min(1, (p.vertical ? p.height - 16 : p.width - 24) / p.len)
        x: p.pos === "left" ? gap - width * (1 - scale) / 2 : p.pos === "right" ? p.width - width - gap + width * (1 - scale) / 2 : (p.width - width) / 2
        y: p.vertical ? (p.height - height) / 2 : p.pos === "top" ? 32 + gap - height * (1 - scale) / 2 : p.height - height - gap + height * (1 - scale) / 2
        Behavior on x { NumberAnimation { duration: 400 * Load.k; easing.type: Load.back } }
        Behavior on y { NumberAnimation { duration: 400 * Load.k; easing.type: Load.back } }
        radius: p.cfg.dockRadius
        color: Qt.rgba(0, 0, 0, p.cfg.dockOpacity)
        opacity: p.cfg.dockOn ? 1 : 0.4

        Repeater {
            model: items
            Item {
                id: app
                required property string key
                required property int index
                readonly property var entry: lib.entryFor(key)
                property bool held: false
                property bool removing: false
                property point at
                width: p.vertical ? p.thick : p.slot
                height: p.vertical ? p.slot : p.thick
                x: held ? at.x - width / 2 : p.vertical ? 0 : 8 + index * p.slot
                y: held ? at.y - height / 2 : p.vertical ? 8 + index * p.slot : 0
                z: held ? 1 : 0
                Behavior on x { enabled: !app.held; NumberAnimation { duration: 240 * Load.k; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: !app.held; NumberAnimation { duration: 240 * Load.k; easing.type: Easing.OutCubic } }

                Image {
                    anchors.centerIn: parent; width: p.cfg.dockSize; height: width; sourceSize: Qt.size(128, 128)
                    source: Quickshell.iconPath(app.entry?.icon ?? app.key, "application-x-executable")
                    opacity: app.removing ? 0.35 : 1
                    scale: app.held ? 1.25 : area.containsMouse ? 1 + p.cfg.dockZoom : 1
                    Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
                }
                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 4 }
                    visible: app.held ? app.removing : area.containsMouse && !p.vertical
                    text: app.removing ? L.t("Прибрати") : app.entry?.name ?? app.key
                    color: "#ffffff"; font.pixelSize: 11; style: Text.Outline; styleColor: "#000000"
                }
                MouseArea {
                    id: area
                    anchors.fill: parent; hoverEnabled: true; preventStealing: true
                    cursorShape: app.held ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point start
                    onPressed: e => start = mapToItem(body, e.x, e.y)
                    onPositionChanged: e => {
                        if (!pressed) return
                        const m = mapToItem(body, e.x, e.y)
                        if (!app.held && Math.abs(m.x - start.x) + Math.abs(m.y - start.y) < 6) return
                        app.at = m; app.held = true; p.dragging = true
                        const out = p.vertical ? Math.max(-m.x, m.x - body.width) : Math.max(-m.y, m.y - body.height)
                        app.removing = out > 24
                        const i = Math.max(0, Math.min(items.count - 1, Math.floor(((p.vertical ? m.y : m.x) - 8) / p.slot)))
                        if (!app.removing && i !== app.index) items.move(app.index, i, 1)
                    }
                    function drop() {
                        if (!app.held) return
                        const gone = app.removing, i = app.index
                        app.held = false; p.dragging = false
                        const list = []
                        for (let n = 0; n < items.count; n++) if (!(gone && n === i)) list.push(items.get(n).key)
                        // останнім рядком: після цього прибрана іконка зникає разом зі своїм кодом
                        p.changed("dockApps", list)
                    }
                    onReleased: drop()
                    onCanceled: drop()
                }
            }
        }
    }
}
