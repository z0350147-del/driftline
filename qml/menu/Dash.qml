import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import qs.qml.core
import qs.qml.ai

Column {
    id: dash
    property var cfg
    property var s
    property var h
    property int tab: 0
    function openVpn() { link.start = 3; tab = 6 }
    signal timerRequested(int min)
    width: 880
    spacing: 10

    function has(k) { return cfg.columns.indexOf(k) >= 0 }
    function time(t) { return Math.floor(t / 60) + ":" + String(Math.floor(t % 60)).padStart(2, "0") }
    // знімок і запис ховають меню, щоб воно не потрапило в кадр
    function capture(what) {
        s.open = false; shots = false
        if (what === "record" && s.tools.recording) s.tools.stop(); else { waitShut.what = what; waitShut.start() }
    }
    property bool shots: false
    // 0 звичайні кнопки, 1 кнопки знімків: старий ряд гасне, і тільки потім виїжджає новий
    property real swap: shots ? 1 : 0
    Behavior on swap { NumberAnimation { duration: dash.cfg.animationMs * Load.k; easing.type: Easing.OutCubic } }
    Timer { id: waitShut; property string what; interval: 520; onTriggered: if (what === "color") dash.s.tools.pickColor(); else if (what === "full") dash.s.tools.wholeScreen(); else dash.s.tools.capture(what === "record", what === "text" ? "text" : "") }
    readonly property var chat: aiTab         // бічне вікно говорить через цю вкладку
    function talk(called) { aiTab.mic(called) }
    function hushVoice() { aiTab.hush() }     // екран заблоковано: мікрофон не лишаємо
    readonly property bool typing: calendarTab.typing || notesTab.typing || aiTab.typing

    readonly property color tileColor: Theme.alt("#1c1c1e", Theme.fade(0.07))

    component Section: Item {
        id: sec
        property int order
        property real k: dash.s.open && visible ? 1 : 0
        width: 880
        opacity: k
        transform: Translate { y: (1 - sec.k) * -16 }
        Behavior on k { SequentialAnimation {
            PauseAnimation { duration: sec.order * 50 }
            NumberAnimation { duration: dash.cfg.animationMs * Load.k; easing.type: Easing.OutCubic }
        } }
    }
    component Box: Rectangle { radius: 32; color: dash.tileColor }
    // кругла або квадратна кнопка, яка пружинить під пальцем
    component Key: Rectangle {
        id: key
        property string icon
        property bool on: false
        signal clicked()
        property bool holds: false     // є що відкрити правим клацом або затисканням
        signal held()
        width: 56; height: 56; radius: height / 2
        onOnChanged: bump.restart()
        function kick() { bump.restart() }
        SequentialAnimation {
            id: bump
            NumberAnimation { target: face; property: "scale"; to: 1.45; duration: 120 }
            NumberAnimation { target: face; property: "scale"; to: 1; duration: 320; easing.type: Load.back; easing.overshoot: 3 }
        }
        color: on ? dash.cfg.color1 : h.containsMouse ? Theme.alt("#3a3a3c", Theme.fade(0.18)) : Theme.alt("#2c2c2e", Theme.fade(0.1))
        scale: h.pressed ? 0.86 : 1
        Behavior on scale { NumberAnimation { duration: 280 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
        Behavior on color { ColorAnimation { duration: 180 * Load.k } }
        Icon { id: face; anchors.centerIn: parent; name: key.icon; tint: key.on ? Theme.bg : Theme.text }
        MouseArea { id: h; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onPressAndHold: e => { if (key.holds) { Sfx.pick(); key.held() } else e.accepted = false }
            onClicked: e => { if (e.button === Qt.LeftButton) { Sfx.pick(); key.clicked() } else if (key.holds) { Sfx.pick(); key.held() } } }
    }
    component Toggle: Column {
        id: tg
        property string label
        property alias icon: k.icon
        property alias on: k.on
        signal clicked()
        property bool menu: false
        signal more()      // кнопка під колом, правий клац або затиснути коло
        property int size: 56
        property int wide: 80
        width: wide; spacing: 4
        // кнопки стрибають по черзі, і коли меню відкрили, і коли ряд змінився (знімок екрана й назад)
        transform: Appear { key: dash.s.open && tg.visible; delay: Math.max(0, tg.x) / 2 + 40; from: 18 }
        onVisibleChanged: if (visible) born.restart()
        SequentialAnimation {
            id: born
            PropertyAction { target: tg; property: "opacity"; value: 0 }
            PauseAnimation { duration: Math.max(0, tg.x) / 2 }
            NumberAnimation { target: tg; property: "opacity"; to: 1; duration: 220 }
        }
        function kick() { k.kick(); tick.restart() }
        NumberAnimation { id: tick; target: lab; property: "scale"; from: 1.5; to: 1; duration: 360; easing.type: Load.back }
        Key { id: k; width: tg.size; height: tg.size; anchors.horizontalCenter: parent.horizontalCenter; onClicked: tg.clicked(); holds: tg.menu; onHeld: tg.more() }
        // де є меню, під колом справжня кнопка зі стрілкою; решта має просто підпис
        Rectangle {
            x: 1; width: tg.wide - 2; height: 22; radius: 11
            color: !tg.menu ? "transparent" : mm.containsMouse ? Qt.alpha(dash.cfg.color1, 0.4) : Theme.fade(0.12)
            Behavior on color { ColorAnimation { duration: 160 * Load.k } }
            scale: mm.pressed ? 0.92 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
            T { id: lab; x: tg.menu ? 6 : 1; width: parent.width - (tg.menu ? 19 : 2); height: parent.height; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; text: tg.label; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8; font.pixelSize: 11; opacity: tg.menu ? 0.95 : 0.7 }
            T { visible: tg.menu; anchors { right: parent.right; rightMargin: mm.containsMouse ? 4 : 7; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 } text: "›"; font { pixelSize: 16; bold: true } Behavior on anchors.rightMargin { NumberAnimation { duration: 160 * Load.k } } }
            MouseArea { id: mm; enabled: tg.menu; anchors { fill: parent; topMargin: -3; bottomMargin: -5 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); tg.more() } }
        }
    }

    Section {
        visible: dash.tab < 5 || dash.tab >= 8
        order: 0; height: 72
        Row {
            x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 16
            T { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(dash.s.now, "HH:mm"); font { pixelSize: 46; bold: true } }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                T {
                    readonly property string day: L.loc.toString(dash.s.now, "dddd")
                    text: day.charAt(0).toUpperCase() + day.slice(1) + ", " + L.loc.toString(dash.s.now, "d MMMM")
                    font { pixelSize: 17; bold: true }
                }
                T { text: dash.s.temp + " · " + dash.s.sky; opacity: 0.55 }
            }
        }
        Row {
            opacity: Math.max(0, 1 - dash.swap * 2); visible: opacity > 0; enabled: !dash.shots
            transform: Translate { x: -dash.swap * 60 }
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            // кожне натискання +5 хв, після 30 вимикає
            Toggle { property int min: 0; size: 46; icon: "timer"; on: min > 0; label: min ? min + L.t(" хв") : L.t("Таймер"); onClicked: { min = (min + 5) % 35; dash.timerRequested(min); kick() } }
            Toggle { size: 46; icon: "shot"; label: L.t("Знімок екрана"); onClicked: dash.shots = true }
            Toggle { size: 46; icon: "image"; label: L.t("Шпалери"); onClicked: dash.s.save("_wall", true) }
            Toggle { size: 46; icon: "apps"; label: L.t("Програми"); onClicked: dash.s.apps() }
            Toggle { size: 46; icon: "tune"; label: L.t("Налаштування"); onClicked: dash.s.settingsOpen() }
        }
        Row {
            opacity: Math.max(0, dash.swap * 2 - 1); visible: opacity > 0; enabled: dash.shots
            transform: Translate { x: (1 - dash.swap) * 60 }
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            Toggle { size: 46; icon: "shot"; label: L.t("Частина екрана"); onClicked: dash.capture("area") }
            Toggle { size: 46; icon: "full"; label: L.t("Весь екран"); onClicked: dash.capture("full") }
            Toggle { size: 46; icon: "text"; label: L.t("Текст з екрана"); onClicked: dash.capture("text") }
            Toggle { size: 46; icon: "pipette"; label: L.t("Колір з екрана"); onClicked: dash.capture("color") }
            Toggle { size: 46; icon: "rec"; on: dash.s.tools.recording; label: on ? L.t("Стоп") : L.t("Запис"); onClicked: dash.capture("record") }
            Toggle { size: 46; icon: "back"; label: L.t("Назад"); onClicked: dash.shots = false }
        }
    }

    readonly property var tabs: MenuKit.order(cfg).filter(id => MenuKit.shown(cfg, id)).map(id => [MenuKit.name(id), id])
    readonly property int first: tabs.length ? tabs[0][1] : 0
    readonly property bool led: has("controls")
    readonly property bool sun: s.tools.brightness >= 0
    // самі кнопки без музики: ширшають, щоб ряд був повний
    readonly property int spare: has("media") ? 0 : sun ? 58 : 84
    function settle() { if ((tab === 0 || tab === 9) && !MenuKit.shown(cfg, tab) && tabs.length) tab = tabs[0][1] }
    onTabsChanged: settle()
    onTabChanged: settle()
    readonly property real tabW: 880 / tabs.length
    // сегментний перемикач вкладок
    Section {
        visible: (dash.tab < 5 || dash.tab >= 8) && (dash.tabs.length > 1 || dash.tab !== 0)
        order: 1; height: 40
        Rectangle { anchors.fill: parent; radius: 20; color: dash.tileColor }
        Rectangle {
            // сховану вкладку можна відкрити з острова: тоді не підсвічуємо жодної
            visible: dash.tabs.some(t => t[1] === dash.tab)
            x: Math.max(0, dash.tabs.findIndex(t => t[1] === dash.tab)) * dash.tabW + 3; y: 3; width: dash.tabW - 6; height: 34; radius: 17; color: Theme.alt("#48484a", Theme.fade(0.16))
            Behavior on x { NumberAnimation { duration: 350 * Load.k; easing.type: Load.back; easing.overshoot: 1.2 } }
        }
        Repeater {
            model: dash.tabs
            Item {
                required property var modelData
                required property int index
                x: index * dash.tabW; width: dash.tabW; height: 40
                T { anchors.centerIn: parent; text: parent.modelData[0]; font.bold: dash.tab === parent.modelData[1]; opacity: dash.tab === parent.modelData[1] ? 1 : 0.6 }
                MouseArea { anchors.fill: parent; onClicked: dash.tab = parent.modelData[1] }
            }
        }
    }

    Section {
        visible: dash.tab === 0 && (dash.led || dash.has("media"))
        order: 2; height: 204
        Row {
            spacing: 12
            Box {
                visible: dash.led
                width: dash.has("media") ? 204 : 880 - (106 + dash.spare) - (dash.sun ? 2 : 1) * (96 + dash.spare) - (dash.sun ? 36 : 24); height: 204
                Grid {
                    anchors.centerIn: parent; columns: 3; columnSpacing: 0; rowSpacing: 12
                    Toggle { wide: dash.has("media") ? 66 : 110; size: 50; icon: "net"; menu: true; label: dash.s.net; on: dash.s.net !== L.t("офлайн"); onClicked: dash.tab = 6; onMore: dash.tab = 6 }
                    Toggle { wide: dash.has("media") ? 66 : 110; size: 50; icon: "bt"; menu: true; label: "Bluetooth"; onMore: dash.tab = 7; on: !!Bluetooth.defaultAdapter?.enabled; onClicked: if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled }
                    Toggle { wide: dash.has("media") ? 66 : 110; size: 50; icon: "shield"; menu: true; label: "VPN"; on: !!dash.s.vpn.active; onMore: dash.openVpn(); onClicked: if (!dash.s.vpn.flip()) dash.openVpn() }
                    Toggle { wide: dash.has("media") ? 66 : 110; size: 50; icon: "moon"; label: L.t("Не турбувати"); on: dash.s.dnd; onClicked: dash.s.dnd = !dash.s.dnd }
                    Toggle { wide: dash.has("media") ? 66 : 110; size: 50; icon: "sun"; label: L.t("Нічне світло"); on: dash.s.night; onClicked: dash.s.night = !dash.s.night }
                    Toggle { wide: dash.has("media") ? 66 : 110; size: 50; icon: "half"; label: L.t("День і ніч"); on: dash.cfg.autoTheme === true; onClicked: dash.s.save("_autoTheme", !dash.cfg.autoTheme) }
                }
            }
            Box {
                id: music
                visible: dash.has("media")
                width: !dash.led ? 880 : dash.sun ? 330 : 438; height: 204
                readonly property bool playing: !!dash.s.player?.isPlaying
                MouseArea { anchors.fill: parent; onClicked: dash.tab = 5 }
                ClippingRectangle {
                    x: 18; y: 18; width: 92; height: 92; radius: 22; color: Theme.alt("#2c2c2e", Theme.fade(0.1))
                    scale: music.playing ? 1 : 0.88
                    Behavior on scale { NumberAnimation { duration: 450 * Load.k; easing.type: Load.back } }
                    Icon { anchors.centerIn: parent; width: 34; height: 34; name: "play" }
                    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: dash.s.player?.trackArtUrl ?? "" }
                }
                T { x: 126; y: 34; width: music.width - 144; text: Song.title(dash.s.player) || L.t("Нічого не грає"); font { pixelSize: 18; bold: true } }
                T { x: 126; y: 62; width: music.width - 144; text: Song.artist(dash.s.player) || (Song.title(dash.s.player) ? "" : L.t("Увімкни музику чи відео")); opacity: 0.55 }
                Slide {
                    cfg: dash.cfg; x: 18; y: 120; width: music.width - 36; active: music.playing
                    value: dash.s.player && dash.s.player.length > 0 ? dash.s.player.position / dash.s.player.length : 0
                    onMoved: v => { if (dash.s.player?.canSeek) dash.s.player.position = v * dash.s.player.length }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 146; spacing: 22
                    Key { width: 46; height: 46; icon: "prev"; onClicked: dash.s.player?.previous() }
                    Key { width: 76; height: 46; on: true; icon: dash.s.player?.isPlaying ? "pause" : "play"; onClicked: dash.s.player?.togglePlaying() }
                    Key { width: 46; height: 46; icon: "next"; onClicked: dash.s.player?.next() }
                }
            }
            Tide {
                visible: dash.sun && dash.led; width: 96 + dash.spare
                icon: "sun"; value: dash.s.tools.brightness; active: dash.s.open && dash.tab === 0
                cfg: dash.cfg; color: dash.tileColor
                onMoved: v => dash.s.tools.setBrightness(v)
            }
            Tide {
                visible: dash.led; width: 96 + dash.spare
                icon: dash.s.muted ? "mute" : "volume"; off: dash.s.muted; value: dash.s.volume; active: dash.s.open && dash.tab === 0
                cfg: dash.cfg; color: dash.tileColor
                onMoved: v => dash.s.setVolume(v)
            }
            Column {
                visible: dash.led; spacing: 12
                Box { width: 106 + dash.spare; height: 96
                    Toggle { anchors.centerIn: parent; icon: "keys"; label: dash.s.layout; onClicked: Wm.nextLayout() } }
                Box { width: 106 + dash.spare; height: 96
                    Toggle { anchors.centerIn: parent; icon: "volume"; label: dash.s.muted ? L.t("Без звуку") : L.t("Звук"); on: dash.s.muted; onClicked: if (dash.s.sink?.audio) dash.s.sink.audio.muted = !dash.s.muted } }
            }
        }
    }

    Section {
        visible: dash.tab === 0 && dash.has("system")
        order: 3; height: 74
        Row {
            id: stats
            spacing: 12
            // з батареєю ноутбука блоків п'ять, тож вони вужчі
            readonly property int count: dash.s.battery >= 0 ? 5 : 4
            Repeater {
                model: stats.count
                Box {
                    id: stat
                    required property int index
                    readonly property var d: index === 4 ? [L.t("Батарея"), dash.s.battery, dash.s.batteryText]
                        : [[L.t("Процесор"), dash.s.cpu, dash.s.deg(dash.s.cpuTemp)], [L.t("Відеокарта"), dash.s.gpu, dash.s.deg(dash.s.gpuTemp)], [L.t("Памʼять"), dash.s.ram, dash.s.ramText], [L.t("Диск"), dash.s.disk, dash.s.diskText]][index]
                    width: (880 - 12 * (stats.count - 1)) / stats.count; height: 74; radius: 26
                    transform: Appear { key: dash.s.open; delay: 160 + stat.index * 70 }
                    T { x: 18; y: 12; text: stat.d[0]; opacity: 0.55; font.pixelSize: 12 }
                    T { id: big; x: 18; y: 30; text: stat.index === 1 && !dash.s.gpuOn ? "—" : Math.round(stat.d[1] * 100) + "%"; font { pixelSize: 22; bold: true } }
                    T { anchors.right: parent.right; anchors.rightMargin: 18; y: 38; text: stat.d[2]; width: Math.min(implicitWidth, stat.width - 42 - big.width); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8; opacity: 0.55; font.pixelSize: 11 }
                    Rectangle { x: 18; y: 62; width: stat.width - 36; height: 4; radius: 2; color: Theme.alt("#3a3a3c", Theme.fade(0.18))
                        Rectangle { width: parent.width * Math.max(0, Math.min(1, stat.d[1])); height: 4; radius: 2; color: dash.cfg.color1
                            Behavior on width { enabled: dash.s.open; NumberAnimation { duration: 300 * Load.k } } } }
                }
            }
        }
    }

    Section {
        visible: dash.tab === 0 && dash.has("status")
        order: 4; height: 20
        T { x: 10; width: 600; text: dash.s.lastNote || L.t("Нових сповіщень немає"); opacity: 0.5; font.pixelSize: 12; textFormat: Text.PlainText }
        T { anchors.right: parent.right; anchors.rightMargin: 10; text: L.t("Оновлень: ") + dash.s.updates; opacity: 0.5; font.pixelSize: 12
            MouseArea { anchors.fill: parent; onClicked: dash.s.checkUpdates() } }
    }

    Item {
        width: 880; height: dash.tab >= 5 && dash.tab < 8 ? 440 : dash.tab === 9 ? 380 : 300; visible: dash.tab > 0
        transform: Appear { side: true; from: 60; key: dash.tab }
        NumberAnimation on opacity { id: fadeIn; from: 0; to: 1; duration: 300 }
        Connections { target: dash; function onTabChanged() { fadeIn.restart() } }
        Calendar { id: calendarTab; cfg: dash.cfg; s: dash.s; visible: dash.tab === 1 }
        Weather { cfg: dash.cfg; visible: dash.tab === 2 }
        Extra { x: 160; width: 560; cfg: dash.cfg; s: dash.s; page: dash.tab; visible: dash.tab === 4 }
        NoteStage { cfg: dash.cfg; s: dash.s; visible: dash.tab === 3 }
        NotesTab { id: notesTab; cfg: dash.cfg; visible: dash.tab === 8 }
        AiTab { id: aiTab; cfg: dash.cfg; s: dash.s; visible: dash.tab === 9 }
        MusicStage { cfg: dash.cfg; s: dash.s; visible: dash.tab === 5; onBack: dash.tab = 0 }
        LinkStage { id: link; vpn: dash.s.vpn; cfg: dash.cfg; s: dash.s; h: dash.h; mode: "wifi"; visible: dash.tab === 6; onBack: dash.tab = 0 }
        LinkStage { vpn: dash.s.vpn; cfg: dash.cfg; s: dash.s; h: dash.h; mode: "bt"; visible: dash.tab === 7; onBack: dash.tab = 0 }
    }
}
