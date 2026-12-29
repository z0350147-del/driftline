import Quickshell
import QtQuick

// сторінка «Оновлення»: яка версія стоїть, яка вийшла, що в ній нового
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    readonly property bool can: Updates.mode === "ok" || Updates.mode === ""
    readonly property bool ask: Updates.fresh && can && !Updates.busy && !Updates.checking
    onVisibleChanged: if (visible) { Updates.look(); if (Date.now() - (Updates.known.at ?? 0) > 600000) Updates.check(); mark.rise() }

    readonly property string title: Updates.phase === "fetch" ? "Завантажую оновлення" : Updates.phase === "restart" ? "Перезапускаю панель"
        : Updates.checking ? "Шукаю оновлення" : Updates.fresh ? "Вийшла версія " + Updates.latest
        : Updates.error === "net" ? "Не вдалося перевірити" : Updates.latest ? "У тебе найновіша версія" : "Ще не перевіряв"
    readonly property string sub: Updates.busy ? "Панель на мить зникне й повернеться сама"
        : ({ net: "GitHub не відповідає. Перевір інтернет і спробуй ще раз", offline: "Не вдалося завантажити. Перевір інтернет", busy: "Спершу зупини запис екрана",
             broken: "Нова версія не запустилась, тому повернув попередню", merge: "Git не зміг поставити нову версію, лишилась попередня",
             diverged: "У твоїй копії є власні коміти, онови її через git", dirty: "У твоїй копії є змінені файли" })[Updates.error]
        ?? "Зараз стоїть " + Updates.version
    readonly property string hint: ({ nogit: "Цю копію встановлено не через git, тому кнопка її не оновить. Нову версію можна взяти на GitHub.",
        foreign: "Ця копія не прив’язана до GitHub Driftline, тому кнопка її не чіпає. Онови її через git.",
        dirty: "Ти змінював файли Driftline. Щоб нічого не затерти, онови сам: git stash, git pull, git stash pop." })[Updates.mode] ?? ""

    // ── стан і кнопка ──
    Rectangle {
        id: hero
        width: 808; height: 176; radius: 28; clip: true
        color: p.ask ? Qt.alpha(p.cfg.color1, 0.16) : Theme.fade(0.055)
        Behavior on color { ColorAnimation { duration: 400 } }
        transform: Appear { from: 30; key: p.visible }
        Logo {
            id: mark
            x: 28; anchors.verticalCenter: parent.verticalCenter; width: 120; height: 120; c1: p.cfg.color1; running: p.visible
        }
        Rectangle {
            id: halo
            anchors.centerIn: mark; width: 120; height: 120; radius: 60; color: "transparent"; border { width: 2; color: p.cfg.color1 }
            opacity: 0
            ParallelAnimation {
                running: p.visible && (p.ask || Updates.busy || Updates.checking); loops: Animation.Infinite
                onStopped: halo.opacity = 0
                NumberAnimation { target: halo; property: "width"; from: 120; to: 168; duration: 1600; easing.type: Easing.OutCubic }
                NumberAnimation { target: halo; property: "height"; from: 120; to: 168; duration: 1600; easing.type: Easing.OutCubic }
                NumberAnimation { target: halo; property: "radius"; from: 60; to: 84; duration: 1600; easing.type: Easing.OutCubic }
                NumberAnimation { target: halo; property: "opacity"; from: 0.7; to: 0; duration: 1600 }
            }
        }
        T { x: 184; y: 52; width: 370; text: p.title; font { pixelSize: 24; bold: true } onTextChanged: hop.restart(); transform: Translate { id: th } NumberAnimation { id: hop; target: th; property: "y"; from: 14; to: 0; duration: 420; easing.type: Easing.OutBack } }
        T { x: 184; y: 88; width: 370; text: p.sub; font.pixelSize: 14; wrapMode: Text.Wrap; maximumLineCount: 2; opacity: 0.65 }
        Rectangle {
            id: go
            readonly property bool on: p.ask
            readonly property bool dead: Updates.busy || Updates.checking
            anchors.right: parent.right; anchors.rightMargin: 28; anchors.verticalCenter: parent.verticalCenter
            width: 200; height: 56; radius: 28; clip: true
            color: on ? p.cfg.color1 : gm.containsMouse && !dead ? Theme.fade(0.18) : Theme.fade(0.1)
            Behavior on color { ColorAnimation { duration: 260 } }
            scale: gm.pressed && !dead ? 0.94 : gm.containsMouse && on ? 1.04 : 1
            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
            // поступ, поки оновлюється
            Rectangle { height: parent.height; radius: 28; color: Qt.alpha(p.cfg.color1, 0.45); visible: Updates.busy; width: !Updates.busy ? 56 : Updates.phase === "fetch" ? 120 : 190; Behavior on width { NumberAnimation { duration: 2600; easing.type: Easing.OutCubic } } }
            Row {
                anchors.centerIn: parent; spacing: 10
                Icon {
                    id: gi
                    anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: p.ask ? "down" : "restart"; tint: go.on ? Theme.bg : Theme.text
                    RotationAnimation on rotation { running: p.visible && go.dead; from: 0; to: 360; duration: 1100; loops: Animation.Infinite; onStopped: gi.rotation = 0 }
                    SequentialAnimation on anchors.verticalCenterOffset {
                        running: p.visible && p.ask; loops: Animation.Infinite; onStopped: gi.anchors.verticalCenterOffset = 0
                        NumberAnimation { to: 4; duration: 420; easing.type: Easing.InOutSine } NumberAnimation { to: -2; duration: 420; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: 200 } PauseAnimation { duration: 700 }
                    }
                }
                T { anchors.verticalCenter: parent.verticalCenter; text: Updates.busy ? "Оновлюю" : Updates.checking ? "Перевіряю" : p.ask ? "Оновити" : "Перевірити"; font { pixelSize: 16; bold: true } color: go.on ? Theme.bg : Theme.text }
            }
            Pulse { id: pulse; tint: p.cfg.color1 }
            MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (go.dead) return; pulse.hit(); if (p.ask) Updates.run(); else Updates.check() } }
        }
    }

    // ── чому кнопка тут не допоможе ──
    Rectangle {
        id: note
        y: 188; width: 808; height: p.hint ? 50 : 0; visible: p.hint !== ""; radius: 18; color: Qt.alpha(p.cfg.color1, 0.14)
        Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: "help"; tint: p.cfg.color1 }
        T { x: 50; width: 740; anchors.verticalCenter: parent.verticalCenter; text: p.hint }
    }

    Column {
        id: opts
        y: note.visible ? 250 : 188; width: 808; spacing: 2
        Repeater {
            model: SettingsKit.options.filter(o => o.p === 17)
            SettingRow { required property var modelData; cfg: p.cfg; o: modelData; first: index === 0; last: index === 1; onChanged: (k, v) => p.changed(k, v) }
        }
    }

    // ── що нового ──
    Rectangle {
        y: opts.y + 146; width: 808; height: parent.height - y; radius: 24; color: Theme.fade(0.055); clip: true
        transform: Appear { from: 30; delay: 140; key: p.visible }
        T { x: 22; y: 20; text: Updates.latest ? "Що нового в " + Updates.latest : "Що нового"; font { pixelSize: 17; bold: true } }
        Btn { cfg: p.cfg; anchors.right: parent.right; anchors.rightMargin: 16; y: 14; icon: "globe"; label: "Усі версії"; onClicked: { p.changed("_link", Updates.site) } }
        Flickable {
            x: 22; y: 60; width: 764; height: parent.height - 70; contentHeight: lines.height + 10; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: lines
                width: parent.width; spacing: 10
                Repeater {
                    model: Updates.news
                    Item {
                        id: li
                        required property string modelData
                        required property int index
                        width: 764; height: lt.height
                        transform: Appear { from: 20; delay: 200 + li.index * 50; key: p.visible }
                        Rectangle { x: 2; y: 6; width: 8; height: 8; radius: 4; color: p.cfg.color1 }
                        T { id: lt; x: 24; width: 736; text: li.modelData; font.pixelSize: 14; wrapMode: Text.Wrap; elide: Text.ElideNone }
                    }
                }
                T { visible: Updates.news.length === 0; text: "Тут з’явиться список змін, коли панель зв’яжеться з GitHub"; opacity: 0.55 }
            }
        }
    }
}
