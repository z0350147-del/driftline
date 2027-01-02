import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

// острів: спокій (найголовніше), наведення (подробиці), активність (подія)
Item {
    id: c
    property var cfg
    property var s
    property bool hovered: false
    property bool peek: false
    readonly property bool playing: !!s.player?.isPlaying
    readonly property bool hasTrack: Song.title(s.player) !== ""
    readonly property var act: activities.current
    // копія лишається під час зникнення, щоб вміст не блимав
    property var last: null
    onActChanged: {
        if (!act) return
        if (act.ring) return
        last = act
        // кожне перемикання мови анімується заново
        // якщо острів ще згорнутий, чекаємо, поки розгорнеться, інакше анімацію не видно
        if (act.icon === "keys") { popWait.duration = live.opacity < 0.5 ? Math.round(cfg.animationMs * 0.5 * Load.k) : 0; pop.restart() }
    }
    implicitWidth: act?.ring ? 430 : act ? 360 : peek ? 500 : row.implicitWidth
    height: act?.ring ? 66 : act ? 48 : peek ? (hasTrack ? 196 : 134) + (shelfOpen ? 72 : 0) + (s.privacy.any ? 30 : 0) : 36

    // ── полиця для файлів ──
    property var shelf: []
    property bool dragging: false    // тягнемо файл з полиці назовні
    readonly property bool shelfOpen: shelf.length > 0 || dropZone.containsDrag
    function shelfAdd(urls) {
        const list = shelf.slice()
        for (const u of urls) if (list.indexOf(String(u)) < 0) list.push(String(u))
        shelf = list
    }
    function shelfRemove(u) { shelf = shelf.filter(x => x !== u) }
    function fileName(u) {
        const n = u.replace(/\/+$/, "").split("/").pop()
        try { return decodeURIComponent(n) } catch (e) { return n }
    }
    // після перетягування острів згортається, якщо мишка вже не над ним
    function release() { if (!hovered) close.restart() }
    DropArea {
        id: dropZone
        anchors.fill: parent
        onEntered: drag => {
            if (!drag.hasUrls) { drag.accepted = false; return }
            close.stop(); wait.stop(); c.peek = true
        }
        onExited: c.release()
        onDropped: drop => { c.shelfAdd(drop.urls); drop.accept(Qt.CopyAction); c.release() }
    }
    readonly property bool timing: activities.remaining > 0
    function startTimer(min) { activities.startTimer(min) }
    function flash(icon, text, right) { activities.flash(icon, text, right, -1) }
    readonly property alias events: activities
    Activities { id: activities; s: c.s; cfg: c.cfg }

    // подробиці відкриваються не одразу, щоб не смикатись, коли мишка пролітає повз
    onHoveredChanged: { if (hovered) { close.stop(); wait.restart() } else { wait.stop(); close.restart() } }
    Timer { id: wait; interval: 220; onTriggered: c.peek = true }
    Timer { id: close; interval: 250; onTriggered: if (!dropZone.containsDrag && !c.dragging) c.peek = false }
    Timer { interval: 1000; repeat: true; running: c.peek && c.playing; onTriggered: c.s.player.positionChanged() }

    readonly property string sky: s.sky
    readonly property bool wet: [L.t("Дощ"), L.t("Злива"), L.t("Гроза")].indexOf(sky) >= 0
    readonly property bool clear: sky === L.t("Ясно")
    readonly property bool night: s.now.getHours() >= 20 || s.now.getHours() < 6

    // цифра, що перекочується
    component Digit: Item {
        id: d
        property string ch
        property string seen
        width: m.width; height: 22; clip: true
        TextMetrics { id: m; text: "0"; font: n.font }
        Component.onCompleted: seen = ch
        onChChanged: if (seen) roll.restart()
        T { id: n; anchors.horizontalCenter: parent.horizontalCenter; text: d.seen; font { pixelSize: 17; bold: true } elide: Text.ElideNone }
        SequentialAnimation {
            id: roll
            NumberAnimation { target: n; property: "y"; to: -22; duration: 180; easing.type: Easing.InCubic }
            ScriptAction { script: { d.seen = d.ch; n.y = 22 } }
            NumberAnimation { target: n; property: "y"; to: 0; duration: 340; easing.type: Load.back; easing.overshoot: 2.5 }
        }
    }

    // значок, що з'являється лише коли є про що сказати
    component Badge: Item {
        id: badge
        property bool show
        property string icon
        property string label
        property color tint: c.cfg.color1
        property real k: show ? 1 : 0
        Behavior on k { NumberAnimation { duration: 380 * Load.k; easing.type: Load.back; easing.overshoot: 2.5 } }
        width: Math.max(0, inner.implicitWidth * k); height: 26; visible: k > 0.02
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        function ring() { swing.restart() }
        Row {
            id: inner; anchors.centerIn: parent; spacing: 3; scale: badge.k
            ActIcon { id: bi; transformOrigin: Item.Top; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: badge.icon; tint: badge.tint }
            T { anchors.verticalCenter: parent.verticalCenter; visible: !!badge.label; text: badge.label; font { pixelSize: 12; bold: true } }
        }
        SequentialAnimation {
            id: swing
            NumberAnimation { target: bi; property: "rotation"; to: 24; duration: 110; easing.type: Easing.OutSine }
            NumberAnimation { target: bi; property: "rotation"; to: -18; duration: 180; easing.type: Easing.InOutSine }
            NumberAnimation { target: bi; property: "rotation"; to: 11; duration: 170; easing.type: Easing.InOutSine }
            NumberAnimation { target: bi; property: "rotation"; to: -5; duration: 160; easing.type: Easing.InOutSine }
            NumberAnimation { target: bi; property: "rotation"; to: 0; duration: 150; easing.type: Easing.InOutSine }
        }
    }

    // ── спокійний стан (і верхній рядок подробиць) ──
    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter; height: 36; spacing: 14
        opacity: c.act ? 0 : 1; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 160 * Load.k } }
        move: Transition { NumberAnimation { property: "x"; duration: 320; easing.type: Easing.OutCubic } }

        // платівка з кільцем прогресу
        Item {
            visible: c.playing && !c.peek
            anchors.verticalCenter: parent.verticalCenter; width: 30; height: 30
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"; strokeColor: c.cfg.color1; strokeWidth: 2; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 15; centerY: 15; radiusX: 14; radiusY: 14; startAngle: -90; sweepAngle: c.s.player?.length > 0 ? 360 * Math.min(1, c.s.player.position / c.s.player.length) : 360 }
                }
            }
            ClippingRectangle {
                anchors.centerIn: parent; width: 24; height: 24; radius: 12; color: Theme.fade(0.15)
                Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: c.s.player?.trackArtUrl ?? ""; sourceSize.width: 64 }
                RotationAnimation on rotation { from: 0; to: 360; duration: 6000; loops: Animation.Infinite; running: c.playing && row.visible && !c.peek && !c.s.covered; paused: running && Load.heavy }
            }
            MouseArea { anchors.fill: parent; onClicked: c.s.openMusic() }
        }

        // робочі столи: активна крапка сама витягується в капсулу
        Item {
            id: ws
            visible: c.cfg.islandSpaces !== false && Wm.spaces
            // спецстоли (від'ємні id) і коротке null під час перемикання ігноруємо
            // кожен монітор показує свій стіл
            readonly property int focused: (Screens.all.length > 1 ? Screens.spaceOf(Screens.seat)?.id : Wm.focusedWorkspace?.id) ?? 0
            property int current: 1
            onFocusedChanged: if (focused > 0) current = focused
            Component.onCompleted: if (focused > 0) current = focused
            readonly property int count: Wm.count(c.cfg.workspaces, current, Screens.seat?.name)
            anchors.verticalCenter: parent.verticalCenter
            // ширина стала, тому острів не "дихає" під час перемикання
            width: c.peek ? cells.implicitWidth : (count - 1) * 13 + 24; height: c.peek ? 24 : 16
            Behavior on width { enabled: !c.peek && ws.ready; NumberAnimation { duration: 340 * Load.k; easing.type: Easing.OutCubic } }
            // стіл понад звичайні виростає з нуля, а зайвий спершу стискається і лише потім зникає
            property bool ready: false
            property int drawn: count
            onCountChanged: if (count > drawn) drawn = count; else trim.restart()
            Timer { id: trim; interval: 420; onTriggered: ws.drawn = ws.count }
            Timer { running: true; interval: 600; onTriggered: ws.ready = true }
            Behavior on height { NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
            Connections { target: c; function onPeekChanged() { if (c.peek) Wm.refreshToplevels() } }

            function go(n) { Screens.go(n, Screens.seat) }
            // колесо над крапками перемикає столи (поза ними, як і було, гучність)
            property real turned: 0
            WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad;
                onWheel: e => {
                    ws.turned += e.angleDelta.y
                    if (Math.abs(ws.turned) < 120) return
                    const n = ws.current + (ws.turned > 0 ? -1 : 1)
                    ws.turned = 0
                    if (n >= 1 && n <= ws.count) ws.go(n)
                }
            }

            Row {
                id: cells
                height: parent.height
                Repeater {
                    model: ws.drawn
                    Item {
                        id: cell
                        required property int index
                        readonly property bool active: ws.current === index + 1 && (!Wm.loose || ws.focused > 0)
                        readonly property var space: Wm.spacesOn(Screens.seat?.name).find(w => w.id === cell.index + 1) ?? null
                        readonly property bool busy: space !== null && (Wm.hypr || space.toplevels.values.length > 0)
                        readonly property var wins: space?.toplevels?.values ?? []
                        readonly property bool iconic: c.peek && wins.length > 0
                        readonly property string appId: wins[0]?.wayland?.appId || wins[0]?.lastIpcObject?.class || ""
                        // 0 крапка, 1 іконка; іконки вистрибують хвилею зліва направо
                        property real m: iconic ? 1 : 0
                        Behavior on m { SequentialAnimation {
                            PauseAnimation { duration: cell.iconic ? cell.index * 40 : 0 }
                            NumberAnimation { duration: cell.iconic ? 380 : 220; easing.type: cell.iconic ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.8 }
                        } }
                        property bool born: !ws.ready
                        Component.onCompleted: born = true
                        property real grow: born && index < ws.count ? 1 : 0
                        Behavior on grow { enabled: ws.ready; NumberAnimation { duration: 340 * Load.k; easing.type: Easing.OutCubic } }
                        width: ((dot.width + 6) * (1 - m) + 26 * m) * grow; height: ws.height; opacity: grow
                        // підсвітка активного столу
                        Rectangle {
                            anchors.centerIn: parent; width: 24; height: 24; radius: 8
                            color: cell.active ? Qt.alpha(c.cfg.color1, 0.35) : Theme.fade(cm.containsMouse ? 0.18 : 0)
                            Behavior on color { ColorAnimation { duration: 280 * Load.k } }
                            opacity: Math.max(0, Math.min(1, cell.m)); visible: opacity > 0
                            scale: (0.5 + 0.5 * cell.m) * (cm.pressed ? 0.85 : cm.containsMouse ? 1.1 : cell.active ? 1.05 : 1)
                            Behavior on scale { enabled: cell.m === 1; NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
                        }
                        Image {
                            id: appIcon
                            anchors.centerIn: parent; width: 18; height: 18; sourceSize: Qt.size(36, 36)
                            source: cell.appId ? Quickshell.iconPath(DesktopEntries.heuristicLookup(cell.appId)?.icon ?? cell.appId, "application-x-executable") : ""
                            opacity: Math.max(0, Math.min(1, cell.m)); visible: opacity > 0
                            scale: 0.3 + 0.7 * cell.m
                            rotation: (1 - cell.m) * -70
                            // інша програма на столі: іконка підстрибує
                            onSourceChanged: if (cell.m > 0.9) hop.restart()
                            transform: Translate { id: lift }
                            SequentialAnimation {
                                id: hop
                                NumberAnimation { target: lift; property: "y"; to: -5; duration: 110; easing.type: Easing.OutQuad }
                                NumberAnimation { target: lift; property: "y"; to: 0; duration: 320; easing.type: Easing.OutBounce }
                            }
                        }
                        Rectangle {
                            id: dot
                            anchors.centerIn: parent
                            width: cell.active ? 18 : 7; height: 7; radius: 3.5
                            opacity: Math.max(0, 1 - cell.m); visible: opacity > 0
                            color: cell.active ? c.cfg.color1 : Theme.fade(cm.containsMouse ? 0.9 : cell.busy ? 0.65 : 0.22)
                            // порожні столи менші; scale не зсуває сусідів
                            scale: cell.active || cell.busy || cm.containsMouse ? 1 : 0.72
                            Behavior on width { NumberAnimation { duration: 300 * Load.k; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 250 * Load.k } }
                            Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                        }
                        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: ws.go(cell.index + 1) }
                    }
                }
            }
        }

        Row {
            id: time
            readonly property string hm: Qt.formatTime(c.s.now, "HHmm")
            anchors.verticalCenter: parent.verticalCenter
            Digit { ch: time.hm.charAt(0) }
            Digit { ch: time.hm.charAt(1) }
            T { text: ":"; font { pixelSize: 17; bold: true } }
            Digit { ch: time.hm.charAt(2) }
            Digit { ch: time.hm.charAt(3) }
        }

        T {
            visible: c.cfg.islandDate === true && !c.peek
            anchors.verticalCenter: parent.verticalCenter; text: L.loc.toString(c.s.now, "ddd, d MMM"); font.pixelSize: 13; opacity: 0.65
        }

        // музика: хвиля; тиша: погода
        Row {
            visible: c.playing && !c.peek
            anchors.verticalCenter: parent.verticalCenter; height: 24; spacing: 3
            Repeater {
                model: 5
                Rectangle {
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3; radius: 2; color: c.cfg.color1
                    height: 4 + 0.2 * (c.s.levels[index * 7 + 3] || 0)
                    Behavior on height { NumberAnimation { duration: 80 } }
                }
            }
        }
        Row {
            visible: !c.playing && !c.peek && c.cfg.islandWeather !== false
            anchors.verticalCenter: parent.verticalCenter; spacing: 5
            SkyIcon { anchors.verticalCenter: parent.verticalCenter; sky: c.s.sky; night: c.night; tint: c.cfg.color1; running: row.visible && !c.s.covered && !Screens.hidden }   // під вікном стоїть: кожен її рух перемальовує весь екран
            T { anchors.verticalCenter: parent.verticalCenter; text: c.s.temp; font { pixelSize: 14; bold: true } }
        }

        LiveChip { show: Calls.talk !== "" && !c.peek; talk: true; since: Calls.since }
        LiveChip { show: c.s.privacy.casting && c.cfg.evCast && !c.peek; since: c.s.privacy.castSince }
        Badge { show: c.s.muted && !c.peek; icon: "mute"; tint: "#ff6b61" }
        Badge { show: c.s.dnd && !c.peek; icon: "moon" }
        Badge { show: c.s.cpuTemp >= 80 && !c.peek; icon: "bolt"; label: c.s.cpuTemp + "°"; tint: "#ff9f43" }
        Badge { show: c.shelf.length > 0 && !c.peek; icon: "apps"; label: c.shelf.length }
        Badge {
            id: bell
            show: c.s.unread > 0 && !c.peek; icon: "bell"; label: c.s.unread
            Connections { target: c.s; function onNotesChanged() { bell.ring() } }
        }
    }


    // ── подробиці при наведенні ──
    component Line: Item {
        id: ln
        property int order
        property real k: c.peek && !c.act ? 1 : 0
        width: 476; anchors.horizontalCenter: parent.horizontalCenter
        opacity: k; visible: k > 0.01
        transform: Translate { y: (1 - ln.k) * -10 }
        Behavior on k { SequentialAnimation {
            PauseAnimation { duration: c.peek ? 70 + ln.order * 60 : 0 }
            NumberAnimation { duration: c.peek ? 320 : 100; easing.type: Easing.OutCubic }
        } }
    }
    component Chip: Rectangle {
        id: chip
        property string icon
        property string label
        property string sub
        property real value: -1      // 0..1 малює кільце
        property color tint: c.cfg.color1
        Behavior on tint { ColorAnimation { duration: 300 * Load.k } }
        property bool percent: false   // підпис рахує відсотки разом із кільцем
        property real num: -1          // окреме число для підпису (гучність)
        property real rolling: num
        Behavior on rolling { NumberAnimation { duration: 350 * Load.k; easing.type: Easing.OutCubic } }
        signal clicked()
        property real shown: Math.max(0, Math.min(1, value))
        // сховане не анімуємо: заміри йдуть весь час
        Behavior on shown { enabled: c.peek; NumberAnimation { duration: 700 * Load.k; easing.type: Easing.OutCubic } }
        width: (476 - 24) / 5; height: 46; radius: 16
        color: Theme.fade(cm.containsMouse ? 0.16 : 0.08)
        Behavior on color { ColorAnimation { duration: 150 * Load.k } }
        scale: cm.pressed ? 0.9 : cm.containsMouse ? 1.05 : 1
        Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
        Item {
            x: 7; width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter
            Shape {
                anchors.fill: parent; visible: chip.value >= 0; preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: "transparent"; strokeColor: Theme.fade(0.14); strokeWidth: 3; PathAngleArc { centerX: 14; centerY: 14; radiusX: 12.5; radiusY: 12.5; startAngle: 0; sweepAngle: 360 } }
                ShapePath { fillColor: "transparent"; strokeColor: chip.tint; strokeWidth: 3; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 14; centerY: 14; radiusX: 12.5; radiusY: 12.5; startAngle: -90; sweepAngle: 360 * chip.shown } }
            }
            SwapIcon { anchors.centerIn: parent; width: chip.value >= 0 ? 13 : 19; height: width; want: chip.icon; tint: chip.tint }
        }
        Smooth {
            x: 39; y: 7; width: parent.width - 43; font { pixelSize: 13; bold: true }
            // числа перераховуються самі, решта тексту перетікає
            readonly property bool counting: chip.percent || chip.num >= 0
            value: counting ? "" : chip.label
            text: counting ? Math.round((chip.percent ? chip.shown : chip.rolling) * 100) + "%" : seen
        }
        Smooth { x: 39; y: 24; width: parent.width - 43; value: chip.percent ? "" : chip.sub; text: chip.percent ? chip.sub : seen; font.pixelSize: 10; dim: 0.6 }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: chip.clicked() }
    }

    Column {
        width: parent.width; y: 42; spacing: 10; clip: true
        height: Math.max(0, c.height - y)
        visible: !c.act && c.height > 44

        Line {
            order: 0; height: 20
            readonly property string day: L.loc.toString(c.s.now, "dddd, d MMMM")
            Smooth { anchors.verticalCenter: parent.verticalCenter; x: 4; value: parent.day.charAt(0).toUpperCase() + parent.day.slice(1); font { pixelSize: 14; bold: true } }
            Smooth { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 4; value: c.s.sky + ", " + c.s.temp; font.pixelSize: 13; dim: 0.7 }
        }
        Line {
            order: 1; height: 46
            Row {
                spacing: 6
                Chip { icon: "bolt"; value: c.s.cpu; percent: true; sub: "CPU " + Math.round(cpuDeg) + "°"; property real cpuDeg: c.s.cpuTemp; Behavior on cpuDeg { enabled: c.peek; NumberAnimation { duration: 700 * Load.k } }
                    tint: c.s.cpuTemp >= 80 ? "#ff9f43" : c.cfg.color1 }
                Chip { icon: "apps"; value: c.s.ram; percent: true; sub: L.t("Пам’ять") }
                Chip { icon: c.s.muted ? "mute" : "volume"; value: c.s.muted ? 0 : c.s.volume; num: c.s.volume; sub: c.s.muted ? L.t("Вимкнено") : L.t("Гучність"); tint: c.s.muted ? "#ff6b61" : c.cfg.color1
                    onClicked: if (c.s.sink?.audio) c.s.sink.audio.muted = !c.s.muted }
                Chip { icon: "keys"; label: c.s.layout.startsWith("Uk") ? L.t("УКР") : c.s.layout.startsWith("En") ? "ENG" : c.s.layout.slice(0, 3); sub: L.t("Мова")
                    onClicked: Wm.nextLayout() }
                // на ноутбуці замість сповіщень заряд
                Chip { visible: c.s.battery < 0; icon: "bell"; label: c.s.unread; sub: c.s.net
                    onClicked: { c.s.open = true } }
                Chip { visible: c.s.battery >= 0; icon: c.s.charging ? "bolt" : "battery"; value: c.s.battery; percent: true; sub: L.t("Батарея")
                    tint: c.s.battery <= 0.2 && !c.s.charging ? "#ff6b61" : c.cfg.color1
                    onClicked: { c.s.open = true } }
            }
        }
        Line {
            order: 1; height: 20; visible: c.s.privacy.any && k > 0.01
            Row {
                anchors.verticalCenter: parent.verticalCenter; x: 4; spacing: 8
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: c.s.privacy.dots[0] ?? "transparent" }
                T { width: 440; text: c.s.privacy.who; font { pixelSize: 13; bold: true } }
            }
        }
        Line {
            id: music
            order: 2; height: 52; visible: c.hasTrack && k > 0.01
            ClippingRectangle {
                width: 52; height: 52; radius: c.playing ? 26 : 14; color: Theme.fade(0.12)
                Behavior on radius { NumberAnimation { duration: 400 * Load.k; easing.type: Load.back } }
                Icon { anchors.centerIn: parent; name: "note"; tint: c.cfg.color1 }
                Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: c.s.player?.trackArtUrl ?? ""; sourceSize.width: 120; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 450 * Load.k } } }
                MouseArea { anchors.fill: parent; onClicked: c.s.openMusic() }
            }
            Smooth { x: 64; y: 4; width: 290; value: Song.title(c.s.player); font { pixelSize: 14; bold: true } }
            Smooth { x: 64; y: 23; width: 290; value: Song.artist(c.s.player); font.pixelSize: 12; dim: 0.6 }
            Rectangle {
                x: 64; y: 45; width: 290; height: 4; radius: 2; color: Theme.fade(0.14)
                Rectangle {
                    height: 4; radius: 2; color: c.cfg.color1
                    width: c.s.player?.length > 0 ? parent.width * Math.min(1, c.s.player.position / c.s.player.length) : 0
                    Behavior on width { NumberAnimation { duration: 900 * Load.k } }
                }
            }
            Row {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Repeater {
                    model: ["prev", "play", "next"]
                    Rectangle {
                        id: btn
                        required property string modelData
                        width: 36; height: 36; radius: 18
                        color: modelData === "play" ? c.cfg.color1 : Theme.fade(pm.containsMouse ? 0.18 : 0.08)
                        scale: pm.pressed ? 0.82 : pm.containsMouse ? 1.1 : 1
                        Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
                        SwapIcon { anchors.centerIn: parent; width: 16; height: 16; want: btn.modelData === "play" && c.playing ? "pause" : btn.modelData; tint: btn.modelData === "play" ? Theme.bg : Theme.text }
                        MouseArea {
                            id: pm; anchors.fill: parent; hoverEnabled: true
                            onClicked: { const p = c.s.player; if (btn.modelData === "prev") p?.previous(); else if (btn.modelData === "next") p?.next(); else p?.togglePlaying() }
                        }
                    }
                }
            }
        }
        Line {
            order: 3; height: 62; visible: c.shelfOpen && k > 0.01
            Rectangle {
                anchors.fill: parent; radius: 16
                color: dropZone.containsDrag ? Qt.alpha(c.cfg.color1, 0.22) : Theme.fade(0.06)
                border.width: dropZone.containsDrag ? 2 : 0; border.color: c.cfg.color1
                Behavior on color { ColorAnimation { duration: 150 * Load.k } }
            }
            T { anchors.centerIn: parent; visible: c.shelf.length === 0; text: L.t("Відпусти, щоб покласти на полицю"); opacity: 0.7 }
            ListView {
                anchors { fill: parent; margins: 6; rightMargin: 40 }
                orientation: ListView.Horizontal; spacing: 6; clip: true
                model: c.shelf
                delegate: Rectangle {
                    id: tile
                    required property string modelData
                    readonly property bool picture: /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(modelData)
                    width: 130; height: 50; radius: 12
                    color: Theme.fade(tileHover.hovered ? 0.18 : 0.09)
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({ "text/uri-list": tile.modelData + "\r\n" })
                    Drag.onDragFinished: { tile.Drag.active = false; c.dragging = false; c.release() }
                    HoverHandler { id: tileHover; cursorShape: Qt.OpenHandCursor }
                    DragHandler {
                        target: null
                        onActiveChanged: if (active) { c.dragging = true; tile.Drag.active = true }
                    }
                    TapHandler { onTapped: Screens.run(["xdg-open", tile.modelData]) }
                    ClippingRectangle {
                        x: 6; y: 7; width: 36; height: 36; radius: 9; color: Theme.fade(0.1)
                        Icon { anchors.centerIn: parent; width: 18; height: 18; name: "apps"; tint: c.cfg.color1; visible: !tile.picture }
                        Image { anchors.fill: parent; visible: tile.picture; source: tile.picture ? tile.modelData : ""; fillMode: Image.PreserveAspectCrop; sourceSize.width: 72; asynchronous: true }
                    }
                    T { x: 48; anchors.verticalCenter: parent.verticalCenter; width: 60; text: c.fileName(tile.modelData); font.pixelSize: 11; elide: Text.ElideMiddle }
                    T {
                        anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                        text: "×"; font.pixelSize: 16; opacity: 0.6
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: c.shelfRemove(tile.modelData) }
                    }
                }
            }
            // прибрати все
            T {
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                visible: c.shelf.length > 0; text: "✕"; font.pixelSize: 15; opacity: 0.6
                MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { c.shelf = []; c.release() } }
            }
        }
    }

    // крапки приватності: на краю острова, тому їх видно і в спокої, і під час подій
    Column {
        x: c.width + 5; y: 18 - height / 2 + (c.act ? 6 : 0); spacing: 3
        // у відкритому меню острів широкий, і крапки опинялись би аж біля краю
        opacity: c.s.open ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 160 * Load.k } }
        Repeater {
            model: c.s.privacy.dots
            Rectangle {
                id: spot
                required property string modelData
                width: 7; height: 7; radius: 3.5; color: modelData
                NumberAnimation on opacity { from: 0; to: 1; duration: 300 }
            }
        }
    }

    Item {
        id: live
        anchors.fill: parent
        opacity: c.act && !c.act.ring ? 1 : 0; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
        readonly property var d: c.last ?? ({ icon: "volume", text: "", right: "", progress: -1 })
        readonly property bool busy: d.progress > 1
        readonly property bool ring: c.cfg.progressStyle === "ring" && d.progress >= 0
        readonly property real room: Math.max(0, width - rt.width - 54 - tail)
        readonly property int tail: d.stop ? 44 : 0

        SequentialAnimation {
            id: pop
            ScriptAction { script: { badge.rotation = -90; slide.y = 16; rt.opacity = 0 } }
            PauseAnimation { id: popWait }
            ParallelAnimation {
            NumberAnimation { target: badge; property: "rotation"; from: -90; to: 0; duration: 320; easing.type: Load.back }
            NumberAnimation { target: slide; property: "y"; from: 16; to: 0; duration: 280; easing.type: Load.back; easing.overshoot: 2.2 }
            NumberAnimation { target: rt; property: "opacity"; from: 0; to: 1; duration: 180 }
            }
        }

        // підключення: по острову пробігає світло
        readonly property color tint: d.tint ?? (d.plug < 0 ? "#ffb27a" : c.cfg.color1)
        Connections { target: c; function onLastChanged() { if (c.last?.plug > 0) sweep.restart(); else sweep.stop() } }
        Rectangle {
            id: glow
            property real k: 1
            visible: sweep.running; x: 12 + (live.width - 174) * k; width: 150; height: parent.height; opacity: 0.45 * Math.sin(Math.PI * k)
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.6; color: live.tint } GradientStop { position: 1; color: "transparent" } }
        }
        SequentialAnimation { id: sweep; PropertyAction { target: glow; property: "k"; value: 0 } PauseAnimation { duration: 540 } NumberAnimation { target: glow; property: "k"; to: 1; duration: 800; easing.type: Easing.InOutSine } }

        // іконка в акцентному колі, з'являється пружно
        Rectangle {
            id: badge
            x: -8; width: 36; height: 36; radius: 18; clip: true
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.alpha(live.tint, 0.22)
            scale: c.act ? 1 : 0.4
            Behavior on scale { NumberAnimation { duration: 420 * Load.k; easing.type: Load.back; easing.overshoot: 2 } }
            Canvas {
                id: arc
                anchors.fill: parent; visible: live.ring
                property real value: live.busy ? 0.28 : Math.max(0, live.d.progress)
                property color tint: c.cfg.color1
                Behavior on value { NumberAnimation { duration: 500 * Load.k; easing.type: Easing.OutCubic } }
                onValueChanged: requestPaint()
                onTintChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d"); g.reset()
                    g.lineWidth = 3.5; g.lineCap = "round"; g.strokeStyle = tint
                    g.beginPath(); g.arc(18, 18, 16, -Math.PI / 2, -Math.PI / 2 + value * 2 * Math.PI); g.stroke()
                }
                RotationAnimation on rotation { running: live.ring && live.busy && live.visible; loops: Animation.Infinite; from: 0; to: 360; duration: 1000; onStopped: arc.rotation = 0 }
            }
            PlugIcon { visible: !!live.d.plug; mode: live.d.plug ?? 0; icon: live.d.icon; tint: live.tint; key: live.d }
            ActIcon {
                id: ai
                visible: !live.d.plug
                x: 9; y: 9; width: 18; height: 18; name: live.d.icon === "bolt" ? "charge" : live.d.icon; key: live.d
                running: live.visible && visible; tint: live.d.icon === "mute" ? "#ff6b61" : live.tint
                // під час завантаження стрілка "падає"
                SequentialAnimation on y {
                    running: live.d.icon === "down" && live.busy && live.visible
                    loops: Animation.Infinite
                    onStopped: ai.y = 9
                    NumberAnimation { from: -18; to: 9; duration: 420; easing.type: Load.back }
                    PauseAnimation { duration: 500 }
                    NumberAnimation { to: 36; duration: 260; easing.type: Easing.InQuad }
                }
            }
        }
        Column {
            id: rt
            transform: Translate { id: slide }
            anchors.right: parent.right; anchors.rightMargin: live.tail; anchors.verticalCenter: parent.verticalCenter
            T { anchors.right: parent.right; text: live.d.right; font { pixelSize: 15; bold: true } }
            T { anchors.right: parent.right; visible: !!live.d.eta; text: live.d.eta ?? ""; font.pixelSize: 11; opacity: 0.6 }
        }
        // зупинити запис
        Rectangle {
            visible: !!live.d.stop
            anchors { right: parent.right; rightMargin: -8; verticalCenter: parent.verticalCenter }
            width: 36; height: 36; radius: 18; color: Qt.alpha("#ff453a", sm.containsMouse ? 0.45 : 0.25)
            scale: sm.pressed ? 0.85 : 1
            Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
            Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 3; color: "#ff453a" }
            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: c.s.tools.stop() }
        }
        T {
            x: 40; y: live.d.progress >= 0 && !live.ring ? 6 : (live.height - height) / 2; width: live.room
            text: live.d.text; font { pixelSize: 14; bold: true }
        }
        Rectangle {
            id: track
            visible: live.d.progress >= 0 && !live.ring; clip: true
            x: 40; y: live.d.text ? 32 : 21; width: live.room; height: 6; radius: 3; color: Theme.fade(0.16)
            // progress 2: кінець невідомий, смужка плаває туди-сюди
            Rectangle {
                id: fill
                width: track.width * (live.busy ? 0.35 : Math.min(1, live.d.progress)); height: 6; radius: 3; color: live.tint
                Behavior on width { enabled: !live.busy; NumberAnimation { duration: 280 * Load.k; easing.type: Easing.OutCubic } }
                SequentialAnimation on x {
                    running: live.busy && live.visible
                    loops: Animation.Infinite
                    onStopped: fill.x = 0
                    NumberAnimation { from: 0; to: track.width - fill.width; duration: 850; easing.type: Easing.InOutCubic }
                    NumberAnimation { to: 0; duration: 850; easing.type: Easing.InOutCubic }
                }
            }
        }
    }
    CallCard { anchors.fill: parent; cfg: c.cfg; ring: c.act?.ring ?? null; on: !!c.act?.ring }
}
