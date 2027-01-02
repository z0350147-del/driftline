import Quickshell
import QtQuick
import qs.qml.core

// сторінка «Оновлення»: яка версія стоїть, яка вийшла, що в ній нового
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    readonly property bool ask: Updates.fresh && Updates.can && !Updates.busy && !Updates.checking
    onVisibleChanged: if (visible) { Updates.look(); if (Date.now() - (Updates.known.at ?? 0) > 600000) Updates.check(); mark.rise() }

    readonly property string title: Updates.phase === "fetch" ? L.t("Завантажую оновлення") : Updates.phase === "pkgs" ? L.t("Доставляю програми") : Updates.phase === "restart" ? L.t("Перезапускаю панель")
        : Updates.checking ? L.t("Шукаю оновлення") : Updates.fresh ? L.t("Вийшла версія ") + Updates.latest
        : Updates.error === "net" ? L.t("Не вдалося перевірити") : Updates.latest ? L.t("У тебе найновіша версія") : L.t("Ще не перевіряв")
    readonly property string sub: Updates.phase === "pkgs" ? L.t("Введи пароль, якщо спитає") : Updates.busy ? L.t("Панель на мить зникне й повернеться сама")
        : Updates.why || L.t("Зараз стоїть ") + Updates.version
    readonly property string hint: ({ own: L.t("Це робоча копія: у ній пишуть код, тому кнопка її не чіпає"),
        foreign: L.t("Ця копія стежить за іншим сховищем, не за GitHub Driftline, тому кнопка її не чіпає"),
        nogit: L.t("Тека Driftline лежить усередині іншого сховища git або закрита для запису, тому кнопка її не чіпає"),
        dirty: Updates.fresh ? L.t("Ти змінював файли Driftline. Оновлення збереже твої зміни") : "" })[Updates.mode] ?? ""

    // ── стан і кнопка ──
    Rectangle {
        id: hero
        width: 808; height: 176; radius: 28; clip: true
        color: p.ask ? Qt.alpha(p.cfg.color1, 0.16) : Theme.fade(0.055)
        Behavior on color { ColorAnimation { duration: 400 * Load.k } }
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
        T { x: 184; y: 52; width: 580 - (hold.upd ? hold.width : go.width); text: p.title; font { pixelSize: 24; bold: true } onTextChanged: hop.restart(); transform: Translate { id: th } NumberAnimation { id: hop; target: th; property: "y"; from: 14; to: 0; duration: 420; easing.type: Load.back } }
        T { x: 184; y: 88; width: 580 - (hold.upd ? hold.width : go.width); text: p.sub; font.pixelSize: 14; wrapMode: Text.Wrap; maximumLineCount: 2; opacity: 0.65 }
        HoldBtn {
            id: hold
            readonly property bool upd: p.ask || Updates.busy
            visible: upd; cfg: p.cfg; anchors.right: parent.right; anchors.rightMargin: 28; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(236, Math.min(280, implicitWidth + 12)); height: 56; size: 15; icon: Updates.busy ? "restart" : "down"; label: Updates.busy ? L.t("Оновлюю") : L.t("Затисни, щоб оновити")
            busy: Updates.busy; progress: Updates.progress; onHeld: Updates.run()
        }
        Rectangle {
            id: go
            visible: !hold.upd
            readonly property bool dead: Updates.checking
            anchors.right: parent.right; anchors.rightMargin: 28; anchors.verticalCenter: parent.verticalCenter
            width: 200; height: 56; radius: 28
            color: gm.containsMouse && !dead ? Theme.fade(0.18) : Theme.fade(0.1)
            Behavior on color { ColorAnimation { duration: 260 * Load.k } }
            scale: gm.pressed && !dead ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } }
            Row {
                anchors.centerIn: parent; spacing: 10
                Icon {
                    id: gi
                    anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: "restart"; tint: Theme.text
                    RotationAnimation on rotation { running: p.visible && go.dead; from: 0; to: 360; duration: 1100; loops: Animation.Infinite; onStopped: gi.rotation = 0 }
                }
                T { anchors.verticalCenter: parent.verticalCenter; text: Updates.checking ? L.t("Перевіряю") : L.t("Перевірити"); font { pixelSize: 16; bold: true } }
            }
            Pulse { id: pulse; tint: p.cfg.color1 }
            MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (go.dead) return; pulse.hit(); Updates.check() } }
        }
    }

    // ── чому кнопка тут не допоможе ──
    Rectangle {
        id: note
        readonly property bool poor: Updates.lack !== "" && !Updates.busy && !p.ask    // оновлення саме доставить, чого бракує
        y: 188; width: 808; height: 50; visible: poor || p.hint !== ""; radius: 18; color: Qt.alpha(p.cfg.color1, 0.14)
        Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: note.poor ? "down" : "help"; tint: p.cfg.color1 }
        T { x: 50; width: note.poor ? 550 : 740; anchors.verticalCenter: parent.verticalCenter; text: note.poor ? L.t("Бракує програм: ") + Updates.lack.split(" ").join(", ") : p.hint }
        HoldBtn { visible: note.poor; cfg: p.cfg; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 180; height: 34; size: 13; label: L.t("Затисни, щоб додати"); onHeld: Updates.supply() }
    }

    Column {
        id: opts
        y: note.visible ? 250 : 188; width: 808; spacing: 2
        Repeater {
            id: rows; model: SettingsKit.page(17, p.cfg)
            SettingRow { required property var modelData; cfg: p.cfg; o: modelData; first: index === 0; last: index === rows.count - 1; onChanged: (k, v) => p.changed(k, v) }
        }
    }

    // ── що нового ──
    Rectangle {
        y: opts.y + opts.height + 24; width: 808; height: parent.height - y; radius: 24; color: Theme.fade(0.055); clip: true
        transform: Appear { from: 30; delay: 140; key: p.visible }
        T { x: 22; y: 20; text: Updates.latest ? L.t("Що нового в ") + Updates.latest : L.t("Що нового"); font { pixelSize: 17; bold: true } }
        Btn { cfg: p.cfg; anchors.right: parent.right; anchors.rightMargin: 16; y: 14; icon: "globe"; label: L.t("Усі версії"); onClicked: { p.changed("_link", Updates.site) } }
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
                T { visible: Updates.news.length === 0; text: L.t("Тут з’явиться список змін, коли панель зв’яжеться з GitHub"); opacity: 0.55 }
            }
        }
    }
}
