import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core
import qs.qml.widgets

// вкладка «Сповіщення»: дзвоник зліва, групи за програмами справа
Item {
    id: n
    property var cfg
    property var s
    property string opened: ""
    width: 880; height: 300
    readonly property color accent: cfg.color1
    readonly property var groups: {
        const out = []
        for (const x of s.notes) { const g = out.find(y => y.app === x.app); if (g) g.list.push(x); else out.push({ app: x.app, list: [x] }) }
        return out
    }
    function when(at) {
        const d = new Date(at), m = Math.floor((s.now - d) / 60000)
        return m < 1 ? L.t("щойно") : m < 60 ? m + L.t(" хв тому") : d.toDateString() === s.now.toDateString() ? Qt.formatTime(d, "HH:mm") : L.loc.toString(d, "d MMM, HH:mm")
    }
    function enter(note) { if (!Apps.known(note)) return; Sfx.pick(); Apps.show(note); s.open = false }
    function dropApp(app) { s.keepNotes(s.notes.filter(x => x.app !== app)) }
    property bool sweeping: false       // «Очистити»: картки вилітають одна за одною
    function dropOne(at) { s.keepNotes(s.notes.filter(x => x.at !== at)) }

    Rectangle {
        width: 250; height: 300; radius: 24; clip: true
        gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(n.accent, 0.24) } GradientStop { position: 0.8; color: Theme.fade(0.07) } }
        // хвилі від дзвоника, коли є сповіщення
        Repeater { model: 2
            Rectangle {
                id: wave
                required property int index
                x: 125 - width / 2; y: 84 - height / 2; width: 84; height: 84; radius: 42; color: "transparent"; border { width: 2; color: n.accent }
                opacity: 0
                SequentialAnimation {
                    running: n.visible && n.s.notes.length > 0 && !n.s.dnd; loops: Animation.Infinite; onStopped: wave.opacity = 0
                    PauseAnimation { duration: wave.index * 900 }
                    ParallelAnimation { NumberAnimation { target: wave; property: "scale"; from: 0.9; to: 2; duration: 1800; easing.type: Easing.OutCubic } NumberAnimation { target: wave; property: "opacity"; from: 0.6; to: 0; duration: 1800 } }
                    PauseAnimation { duration: 900 - wave.index * 900 + 900 }
                }
            } }
        Rectangle { x: 83; y: 42; width: 84; height: 84; radius: 42; color: n.s.dnd ? Theme.fade(0.14) : n.accent; Behavior on color { ColorAnimation { duration: 300 * Load.k } }
            Icon {
                id: bell
                anchors.centerIn: parent; width: 40; height: 40; name: n.s.dnd ? "moon" : "bell"; tint: n.s.dnd ? Theme.text : Theme.bg; transformOrigin: Item.Top
                SequentialAnimation on rotation { running: n.visible && !n.s.dnd && n.s.notes.length > 0; loops: Animation.Infinite; onStopped: bell.rotation = 0
                    NumberAnimation { to: 18; duration: 110; easing.type: Easing.OutSine } NumberAnimation { to: -15; duration: 190; easing.type: Easing.InOutSine } NumberAnimation { to: 9; duration: 180 } NumberAnimation { to: -4; duration: 160 } NumberAnimation { to: 0; duration: 140 } PauseAnimation { duration: 2600 } }
            }
        }
        WgRoll { anchors.horizontalCenter: parent.horizontalCenter; y: 140; text: String(n.s.notes.length); size: 40; visible: n.s.notes.length > 0 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: n.s.notes.length ? 194 : 164; opacity: 0.7; font.pixelSize: 14; text: n.s.notes.length ? L.t("сповіщень, програм: ") + n.groups.length : n.s.dnd ? L.t("Не турбувати") : L.t("Усе прочитано") }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 240; spacing: 6
            Repeater { model: [["moon", L.t("Не турбувати")], ["trash", L.t("Очистити")]]
                Rectangle {
                    id: bt
                    required property var modelData
                    required property int index
                    readonly property bool on: index === 0 && n.s.dnd
                    width: index ? 102 : 126; height: 44; radius: 22; color: on ? n.accent : Theme.fade(bm.containsMouse ? 0.2 : 0.1); opacity: index === 1 && !n.s.notes.length ? 0.4 : 1
                    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                    scale: bm.pressed ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
                    Row { anchors.centerIn: parent; spacing: 7
                        Icon { anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: bt.modelData[0]; tint: bt.on ? Theme.bg : Theme.text }
                        T { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, bt.width - 42); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; elide: Text.ElideNone; text: bt.modelData[1]; color: bt.on ? Theme.bg : Theme.text; font.bold: true } }
                    MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (bt.index === 0) n.s.dnd = !n.s.dnd; else if (n.s.notes.length && !n.sweeping) { n.sweeping = true; wipe.start() } } }
                } }
        }
    }

    // порожньо: місяць дрімає
    Item {
        x: 260; width: 620; height: 300; opacity: n.s.notes.length ? 0 : 1; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 350 * Load.k } }
        // стало порожньо: усе виринає зі стрибком
        scale: n.s.notes.length ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: 520 * Load.k; easing.type: Load.back; easing.overshoot: 2.2 } }
        Rectangle { anchors.fill: parent; radius: 24; color: Theme.fade(0.05) }
        SkyIcon { x: 270; y: 74; width: 80; height: 80; sky: L.t("Ясно"); night: true; tint: n.accent; running: n.visible && parent.visible }
        Repeater { model: 3
            T { id: zz; required property int index; x: 346 + index * 16; text: "z"; color: n.accent; font { pixelSize: 16 + index * 5; bold: true }
                property real t: 0
                y: 84 - index * 18 - t * 14; opacity: Math.sin(Math.PI * t)
                SequentialAnimation on t { running: n.visible && zz.parent.visible; loops: Animation.Infinite; PauseAnimation { duration: zz.index * 450 } NumberAnimation { from: 0; to: 1; duration: 1700 } PauseAnimation { duration: 1350 - zz.index * 450 } } } }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 178; text: L.t("Тут тихо"); font { pixelSize: 20; bold: true } }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 208; text: L.t("Нові сповіщення зберуться тут за програмами"); opacity: 0.6 }
    }

    ListView {
        id: list
        x: 260; width: 620; height: 300; clip: true; spacing: 8
        model: ScriptModel { values: n.groups.map(g => g.app) }
        Timer { id: wipe; interval: 300 + 70 * Math.max(0, Math.min(n.groups.length, 5) - 1); onTriggered: { n.s.keepNotes([]); Qt.callLater(() => n.sweeping = false) } }
        // прибрали одну групу: картка відлітає, решта під'їжджають
        remove: Transition { NumberAnimation { property: "x"; to: 660; duration: n.sweeping ? 0 : 280; easing.type: Easing.InCubic } NumberAnimation { property: "opacity"; to: 0; duration: n.sweeping ? 0 : 280 } }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 250 } NumberAnimation { property: "scale"; from: 0.85; to: 1; duration: 420; easing.type: Load.back } }
        displaced: Transition { NumberAnimation { properties: "y"; duration: 340; easing.type: Easing.OutCubic } NumberAnimation { properties: "opacity,scale"; to: 1; duration: 200 } }
        removeDisplaced: Transition { SequentialAnimation { PauseAnimation { duration: n.sweeping ? 0 : 160 } NumberAnimation { properties: "y"; duration: 300; easing.type: Easing.OutCubic } } }
        delegate: Item {
            id: grp
            required property string modelData
            required property int index
            property var g: ({ app: "", list: [] })
            readonly property var fresh: n.groups.find(x => x.app === modelData)
            onFreshChanged: if (fresh) g = fresh
            Component.onCompleted: if (fresh) g = fresh
            readonly property bool open: n.opened === modelData
            readonly property var top0: g.list[0] ?? ({ text: "", body: "", at: 0 })
            width: 620; height: 64 + inner.height
            transform: [ Appear { side: true; from: 70; delay: Math.min(grp.index, 5) * 60; key: n.visible }, Translate { id: fly } ]
            SequentialAnimation {
                running: n.sweeping      // назад не повертаємо: картку зараз приберуть разом зі сповіщенням
                PauseAnimation { duration: Math.min(grp.index, 4) * 70 }
                ParallelAnimation {
                    NumberAnimation { target: fly; property: "x"; to: 660; duration: 300; easing.type: Easing.InBack; easing.overshoot: 1.4 }
                    NumberAnimation { target: grp; property: "opacity"; to: 0; duration: 300; easing.type: Easing.InCubic }
                }
            }
            // стос: за карткою визирають наступні
            Rectangle { visible: grp.g.list.length > 1; x: 14; y: 8; width: 592; height: 62; radius: 20; color: Theme.fade(0.05); opacity: grp.open ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } }
            Rectangle {
                id: card
                width: 620; height: 64; radius: 22; color: Qt.tint(Theme.alt("#141416", Theme.bg), Theme.fade(cm.containsMouse ? 0.12 : 0.07))
                opacity: 1 - Math.abs(x) / 500
                Behavior on x { enabled: !cm.drag.active; NumberAnimation { duration: 260 * Load.k; easing.type: Load.back } }
                MouseArea {
                    id: cm
                    anchors.fill: parent; hoverEnabled: true; drag { target: card; axis: Drag.XAxis; threshold: 8 }
                    property bool dragged: false
                    onPressed: dragged = false
                    onPositionChanged: if (drag.active) dragged = true
                    onReleased: { if (Math.abs(card.x) > 140) n.dropApp(grp.modelData); else card.x = 0 }
                    onClicked: if (!dragged) { if (grp.g.list.length === 1) n.enter(grp.top0); else n.opened = grp.open ? "" : grp.modelData }
                }
                ClippingRectangle {
                    x: 12; y: 12; width: 40; height: 40; radius: 13; color: Qt.alpha(n.accent, 0.25)
                    id: pic
                    readonly property string icon: Quickshell.iconPath(grp.top0.icon || (DesktopEntries.heuristicLookup(grp.modelData)?.icon ?? ""), true) || ""
                    T { anchors.centerIn: parent; visible: !pic.icon; text: grp.modelData.charAt(0).toUpperCase(); color: n.accent; font { pixelSize: 18; bold: true } }
                    IconImage { anchors.centerIn: parent; width: 28; height: 28; visible: !!pic.icon; source: pic.icon }
                }
                T { x: 66; y: 13; width: 380; maximumLineCount: 1; text: grp.modelData; font.bold: true }
                T { x: 66; y: 33; width: 400; maximumLineCount: 1; text: grp.top0.text + (grp.top0.body ? ": " + grp.top0.body : ""); opacity: 0.6; font.pixelSize: 12 }
                T { anchors { right: parent.right; rightMargin: 96; verticalCenter: parent.verticalCenter } text: n.when(grp.top0.at); opacity: 0.5; font.pixelSize: 12 }
                Rectangle { anchors { right: parent.right; rightMargin: 48; verticalCenter: parent.verticalCenter } width: 32; height: 26; radius: 13; color: n.accent; visible: grp.g.list.length > 1; T { anchors.centerIn: parent; text: grp.g.list.length; color: Theme.bg; font { pixelSize: 12; bold: true } } }
                T { anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: "×"; font.pixelSize: 19; opacity: xm.containsMouse ? 1 : 0.5; MouseArea { id: xm; anchors.fill: parent; anchors.margins: -10; hoverEnabled: true; onClicked: n.dropApp(grp.modelData) } }
            }
            Item {
                id: inner
                y: 64; width: 620; clip: true
                height: grp.open ? kids.height + 6 : 0
                Behavior on height { NumberAnimation { duration: 340 * Load.k; easing.type: Easing.OutCubic } }
                Column {
                    id: kids
                    y: 6; spacing: 4
                    Repeater { model: grp.open || inner.height > 0 ? grp.g.list : []
                        Rectangle {
                            id: kid
                            ParallelAnimation {
                                id: leave
                                NumberAnimation { target: kid; property: "x"; to: 640; duration: 240; easing.type: Easing.InCubic }
                                NumberAnimation { target: kid; property: "opacity"; to: 0; duration: 240 }
                                onFinished: n.dropOne(kid.modelData.at)
                            }
                            required property var modelData
                            required property int index
                            x: 24; width: 596; height: kid.modelData.body ? 48 : 38; radius: 15; color: Theme.fade(kx.containsMouse || km.containsMouse ? 0.1 : 0.05)
                            transform: Appear { side: true; from: 30; delay: Math.min(kid.index, 8) * 35 }
                            MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Apps.known(kid.modelData) ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: n.enter(kid.modelData) }
                            Rectangle { x: -14; y: kid.height / 2 - 3; width: 6; height: 6; radius: 3; color: n.accent; opacity: 0.7 }
                            T { x: 16; y: kid.modelData.body ? 7 : 11; width: 420; maximumLineCount: 1; text: kid.modelData.text; font.bold: true }
                            T { x: 16; y: 26; width: 440; maximumLineCount: 1; text: kid.modelData.body ?? ""; opacity: 0.6; font.pixelSize: 12 }
                            T { anchors { right: parent.right; rightMargin: 48; verticalCenter: parent.verticalCenter } text: n.when(kid.modelData.at); opacity: 0.45; font.pixelSize: 11 }
                            T { anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: "×"; font.pixelSize: 17; opacity: kx.containsMouse ? 1 : 0.45; MouseArea { id: kx; anchors.fill: parent; anchors.margins: -9; hoverEnabled: true; onClicked: if (!leave.running) leave.start() } }
                        } }
                }
            }
        }
    }
}
