import Quickshell
import QtQuick
import qs.qml.core

// клавіатура емодзі, як на айфоні: сітка, а внизу розділи
Item {
    id: v
    property var cfg
    property string query
    property int cat: 0
    property bool live: false
    property string basket: ""          // зібране через SHIFT
    signal done()
    onLiveChanged: if (live) { Emoji.on = true; basket = ""; cat = Emoji.often.length ? 0 : 1; grid.currentIndex = 0 }
    onQueryChanged: grid.currentIndex = 0
    readonly property var shown: !live ? [] : query ? Emoji.find(query) : cat === 0 ? Emoji.often : Emoji.groups[cat - 1] ?? []
    readonly property string now: shown[grid.currentIndex] ?? ""
    function turn(n) { Sfx.pick(); go((cat + n + Emoji.cats.length) % Emoji.cats.length) }
    function go(n) { const first = Emoji.often.length ? 0 : 1; way = n >= cat ? 1 : -1; cat = Math.max(first, n); grid.currentIndex = 0; grid.contentY = 0; slip.restart() }
    property int way: 1
    function key(e) {
        if (e.key === Qt.Key_Left) grid.moveCurrentIndexLeft()
        else if (e.key === Qt.Key_Right) grid.moveCurrentIndexRight()
        else if (e.key === Qt.Key_Up) grid.moveCurrentIndexUp()
        else if (e.key === Qt.Key_Down) grid.moveCurrentIndexDown()
        else if (e.key === Qt.Key_Tab && !query) turn(1)
        else if (e.key === Qt.Key_Backtab && !query) turn(-1)
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) take(now, !!(e.modifiers & Qt.ShiftModifier))
        else return false
        return true
    }
    function take(c, more) {
        if (!c) { if (basket) done(); return }
        const out = Emoji.dress(c)
        basket += out
        Quickshell.execDetached(["wl-copy", "--", basket])
        // «часті» перебудовуються після закриття, щоб сітка не стрибала під пальцем
        fresh = fresh.concat(out)
        if (!more) done()
    }
    property var fresh: []
    onVisibleChanged: if (!visible) { for (const c of fresh) Emoji.used(c); fresh = [] }

    T {
        x: 10; y: 2; width: parent.width - 170; opacity: 0.6; font { pixelSize: 13; bold: true }
        text: v.query && !v.shown.length ? L.t("Нічого не знайдено") : v.basket ? L.t("Скопійовано: ") + v.basket : grid.active && v.now ? Emoji.name(Emoji.bare(v.now)) : v.query ? L.t("Емодзі") : Emoji.cats[v.cat][1]
    }
    // колір шкіри
    Row {
        anchors { right: parent.right; rightMargin: 10 } y: 1; spacing: 2
        Repeater {
            model: 6
            Rectangle {
                required property int index
                width: 24; height: 24; radius: 12; color: Emoji.tone === index ? Theme.fade(0.2) : "transparent"
                Text { anchors.centerIn: parent; text: "✋" + (parent.index ? String.fromCodePoint(0x1F3FA + parent.index) : ""); font { family: Emoji.family; pixelSize: 14 } }
                MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); Emoji.tone = parent.index } }
            }
        }
    }
    GridView {
        id: grid
        property bool active: false
        x: 6; y: 30; width: parent.width - 12; height: parent.height - y - 50; clip: true
        readonly property int cols: Math.floor(width / 54)
        cellWidth: width / cols; cellHeight: 54
        model: v.shown; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 200; reuseItems: true
        highlightMoveDuration: 120
        onCurrentIndexChanged: active = true
        highlight: Rectangle { radius: 14; color: Theme.fade(0.14) }
        transform: Translate { id: shift }
        ParallelAnimation { id: slip
            NumberAnimation { target: shift; property: "x"; from: 40 * v.way; to: 0; duration: 240; easing.type: Easing.OutCubic }
            NumberAnimation { target: grid; property: "opacity"; from: 0; to: 1; duration: 200 } }
        delegate: Item {
            id: cell
            required property string modelData
            required property int index
            width: grid.cellWidth; height: grid.cellHeight
            Text {
                anchors.centerIn: parent; text: Emoji.dress(cell.modelData); font { family: Emoji.family; pixelSize: 34 }
                scale: em.pressed ? 0.8 : em.containsMouse ? 1.16 : 1
                Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
            }
            MouseArea { id: em; anchors.fill: parent; hoverEnabled: true; onPositionChanged: grid.currentIndex = cell.index
                onClicked: e => { Sfx.pick(); v.take(cell.modelData, !!(e.modifiers & Qt.ShiftModifier)) } }
        }
    }
    // розділи
    Rectangle {
        y: parent.height - 44; x: 10; width: parent.width - 20; height: 38; radius: 19; color: Theme.fade(0.07)
        opacity: v.query ? 0.4 : 1
        readonly property real step: (width - 8) / Emoji.cats.length
        Rectangle { x: 4 + v.cat * parent.step + (parent.step - 34) / 2; y: 2; width: 34; height: 34; radius: 17; color: Theme.fade(0.16); visible: !v.query; Behavior on x { NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } } }
        Repeater {
            model: Emoji.cats
            Item {
                id: tab
                required property var modelData
                required property int index
                x: 4 + index * parent.step; width: parent.step; height: 38
                opacity: index === 0 && !Emoji.often.length ? 0.3 : v.cat === index ? 1 : 0.65
                Icon { visible: tab.index === 0; anchors.centerIn: parent; width: 19; height: 19; name: "timer" }
                Text { visible: tab.index > 0; anchors.centerIn: parent; text: tab.index ? tab.modelData[0] : ""; font { family: Emoji.family; pixelSize: 18 } }
                MouseArea { anchors.fill: parent; enabled: !v.query; onClicked: { Sfx.pick(); v.go(tab.index) } }
            }
        }
    }
}
