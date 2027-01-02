import Quickshell
import QtQuick
import QtQuick.Shapes
import qs.qml.core

// Wi-Fi в острові, у стилі музики: зліва коло, справа мережі.
// Під'єднатися чи відключитися: затисни мережу.
Item {
    id: w
    property var stage          // LinkStage: уся робота з nmcli там
    readonly property var cfg: stage.cfg
    readonly property var active: stage.active
    readonly property bool busy: stage.status === L.t("Зачекай…")
    property string target: ""  // мережа, з якою зараз працюємо
    property string wrong: ""
    property bool holding: false
    property var shown: []      // список не перебудовується, поки тримаєш
    property real arrive: 0
    property int page: 0
    property real clock: 0
    property real strength: active?.signal ?? 0
    Behavior on strength { NumberAnimation { duration: 700 * Load.k; easing.type: Easing.OutCubic } }
    FrameAnimation { running: w.visible; onTriggered: w.clock += frameTime }
    readonly property var tabs: [L.t("Мережі"), L.t("Швидкість"), L.t("Деталі"), "VPN"]
    readonly property int tabW: 390 / tabs.length
    readonly property bool cable: stage.cable
    readonly property bool linked: stage.net.iface !== ""
    readonly property real peak: Math.max(200000, ...stage.hist)

    function sync() { if (!holding) shown = stage.powered && stage.wifi ? stage.items : [] }
    onHoldingChanged: sync()
    Component.onCompleted: { sync(); if (visible) intro.restart() }
    Connections {
        target: w.stage
        function onItemsChanged() { w.sync() }
        function onPoweredChanged() { w.sync() }
        function onStatusChanged() { if (w.stage.status === L.t("Не вдалося")) w.fail(w.target) }
    }
    readonly property string activeName: active ? active.name : ""
    onActiveNameChanged: if (visible) { celebrate.restart(); wrong = "" }
    onVisibleChanged: if (visible) { wrong = ""; holding = false; page = stage.start >= 0 ? stage.start : stage.cable ? 1 : 0; stage.start = -1; sync(); intro.restart() }
    onCableChanged: if (cable && page === 0) page = 1

    function fail(name) { wrong = name; shiver.restart() }
    function pick(n) { wrong = ""; target = n.name; stage.pick(n) }
    function join(name, pass) {
        wrong = ""; target = name
        if (pass.length < 8) return fail(name)
        stage.asking = ""; stage.run(["device", "wifi", "connect", name, "password", pass], name, true)
    }

    ParallelAnimation {
        id: intro
        NumberAnimation { target: left; property: "x"; from: -50; to: 0; duration: w.cfg.animationMs * Load.k; easing.type: Load.back }
        NumberAnimation { target: right; property: "x"; from: 372; to: 322; duration: w.cfg.animationMs * Load.k; easing.type: Load.back }
        NumberAnimation { target: w; property: "opacity"; from: 0; to: 1; duration: 300 }
        NumberAnimation { target: w; property: "arrive"; from: 0; to: 1; duration: 750 }
    }

    component Arcs: Item {
        id: arcs
        property color tint
        property int level: 100
        property real u: 1
        property bool live: false
        width: 28 * u; height: 24 * u
        Repeater {
            model: 3
            Shape {
                id: arc
                required property int index
                readonly property real r: (7 + index * 5.5) * arcs.u
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                opacity: arcs.level > index * 33 ? (arcs.live ? 0.4 + 0.6 * Math.max(0, Math.sin(w.clock * 3.4 - index * 1.2)) : 1) : 0.22
                ShapePath {
                    strokeColor: arcs.tint; strokeWidth: 2.4 * arcs.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 14 * arcs.u; centerY: 21 * arcs.u; radiusX: arc.r; radiusY: arc.r; startAngle: -135; sweepAngle: 90 }
                }
            }
        }
        Rectangle { x: 14 * arcs.u - width / 2; y: 21 * arcs.u - height / 2; width: 4.6 * arcs.u * (arcs.live ? 1 + 0.18 * Math.sin(w.clock * 3.4 + 1.2) : 1); height: width; radius: width / 2; color: arcs.tint; antialiasing: true }
    }
    component Round: Rectangle {
        id: rb
        property string icon
        property bool on: false
        property real turn: 0
        Behavior on turn { NumberAnimation { duration: 700 * Load.k; easing.type: Easing.OutCubic } }
        signal clicked()
        width: 40; height: 40; radius: on ? 16 : 20
        color: on ? w.cfg.color1 : h.containsMouse ? Theme.fade(0.18) : Theme.fade(0.08)
        scale: h.pressed ? 0.88 : h.containsMouse ? 1.08 : 1
        Behavior on radius { NumberAnimation { duration: 250 * Load.k } }
        Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
        Behavior on color { ColorAnimation { duration: 180 * Load.k } }
        Icon { anchors.centerIn: parent; rotation: rb.turn; name: rb.icon; tint: rb.on ? Theme.bg : Theme.text }
        MouseArea { id: h; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); rb.clicked() } }
    }

    // ── ліва картка: коло з поділками сигналу, як спектр у музиці ──
    Card {
        id: left
        cfg: w.cfg; width: 310; height: 440

        Item {
            id: dial
            property real dx: 0
            property real spin: 0
            x: 20 + dx; y: 24; width: 270; height: 270
            NumberAnimation on spin { from: 0; to: 48; duration: 1100; loops: Animation.Infinite; running: w.busy && w.visible }
            SequentialAnimation {
                id: shiver
                NumberAnimation { target: dial; property: "dx"; to: 14; duration: 55 }
                NumberAnimation { target: dial; property: "dx"; to: -12; duration: 90 }
                NumberAnimation { target: dial; property: "dx"; to: 7; duration: 70 }
                NumberAnimation { target: dial; property: "dx"; to: 0; duration: 60 }
            }
            Repeater {
                model: 48
                Item {
                    id: tick
                    required property int index
                    // скільки поділок горить = сила сигналу; під час підключення біжить хвиля
                    readonly property real k: w.cable ? Math.sqrt(w.stage.hist[12 + index] / w.peak) * Math.min(1, w.arrive * 1.2)
                        : w.busy ? Math.max(0, 1 - ((w.spin - index + 48) % 48) / 16)
                        : w.active && index < w.active.signal * 0.48 * Math.min(1, w.arrive * 1.2) ? 1 : 0
                    x: 135; y: 135; rotation: index * 7.5
                    property real level: k
                    Behavior on level { NumberAnimation { duration: w.cable ? 700 : 160; easing.type: Easing.OutCubic } }
                    readonly property real wave: 0.74 + 0.26 * Math.sin(w.clock * 3.2 - index * Math.PI / 6)
                    readonly property real comet: Math.pow(Math.max(0, Math.cos(index * Math.PI / 24 - w.clock * 1.7)), 14)
                    Rectangle {
                        x: -2; width: 4; radius: 2
                        height: 8 + 13 * tick.level * tick.wave + 5 * tick.comet; y: -106 - height
                        antialiasing: true
                        color: w.wrong !== "" ? "#ff5d6c" : w.cfg.color1
                        opacity: Math.min(1, 0.2 + 0.8 * tick.level + 0.55 * tick.comet)
                    }
                }
            }
            // хвиля після підключення чи відключення
            Rectangle {
                id: ripple
                property real q: 1
                anchors.centerIn: parent; width: 168 + 100 * q; height: width; radius: width / 2
                color: "transparent"; border { width: 3; color: w.cfg.color1 }
                opacity: 1 - q
                NumberAnimation { id: celebrate; target: ripple; property: "q"; from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic }
            }
            Item {
                id: sonar
                anchors.fill: parent
                readonly property bool on: w.busy || (w.cable ? w.linked : !!w.active)
                opacity: on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 500 * Load.k } }
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        readonly property real q: (w.clock * (w.busy ? 1.1 : 0.38) + index / 3) % 1
                        anchors.centerIn: parent; width: 168 + 92 * q; height: width; radius: width / 2
                        color: "transparent"; antialiasing: true
                        border { width: 2; color: w.wrong !== "" ? "#ff5d6c" : w.cfg.color1 }
                        opacity: 0.5 * (1 - q)
                    }
                }
            }
            Rectangle {
                id: core
                property real pop: 1
                anchors.centerIn: parent; width: 168; height: 168; radius: 84
                transform: Scale {
                    origin.x: 84; origin.y: 84
                    xScale: core.pop * (sonar.on ? 1 + 0.022 * Math.sin(w.clock * 2.4) : 1)
                    yScale: xScale
                }
                SequentialAnimation {
                    id: bounce
                    NumberAnimation { target: core; property: "pop"; to: 0.88; duration: 90 }
                    NumberAnimation { target: core; property: "pop"; to: 1; duration: 520; easing.type: Easing.OutElastic }
                }
                color: w.wrong !== "" ? "#ff5d6c" : (w.cable ? w.linked : w.active) ? w.cfg.color1 : Theme.fade(0.1)
                Behavior on color { ColorAnimation { duration: 300 * Load.k } }
                scale: celebrate.running ? 1.06 : cm.containsMouse ? 1.04 : w.active || (w.cable && w.linked) ? 1 : 0.94
                Behavior on scale { NumberAnimation { duration: 400 * Load.k; easing.type: Load.back } }
                Arcs { live: sonar.on; visible: !w.cable; anchors.centerIn: parent; u: 3.6; level: w.active?.signal ?? 100; tint: w.active || w.wrong !== "" ? Theme.bg : Theme.text }
                Icon { visible: w.cable; anchors.centerIn: parent; anchors.verticalCenterOffset: 4 * Math.sin(w.clock * 2); width: 88; height: 88; name: "net"; tint: w.linked ? Theme.bg : Theme.text }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: { bounce.restart(); celebrate.restart() } }
            }
        }

        T { x: 16; y: 304; width: 278; horizontalAlignment: Text.AlignHCenter
            id: title
            onTextChanged: rise.restart()
            transform: Translate { id: lift }
            ParallelAnimation {
                id: rise
                NumberAnimation { target: title; property: "opacity"; from: 0; to: 1; duration: 320 }
                NumberAnimation { target: lift; property: "y"; from: 14; to: 0; duration: 420; easing.type: Load.back }
            }
            text: w.cable ? L.t("Кабель") : w.active ? w.active.name : "Wi-Fi"; font { pixelSize: 17; bold: true } }
        T { x: 16; y: 328; width: 278; horizontalAlignment: Text.AlignHCenter; opacity: 0.65; color: w.wrong !== "" ? "#ff8b96" : Theme.text
            text: w.cable ? (w.linked ? L.t("Під’єднано") : L.t("Не під’єднано")) : w.wrong !== "" ? L.t("Не вдалося. Перевір пароль") : w.busy ? L.t("Зачекай…") : !w.stage.managed ? (w.stage.iwd ? L.t("Мережею керує iwd") : L.t("NetworkManager вимкнено")) : !w.stage.powered ? L.t("Вимкнено") : w.active ? L.t("Під’єднано") : L.t("Не під’єднано") }
        T { x: 16; y: 348; width: 278; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; opacity: 0.5
            text: w.cable ? "↓ " + w.stage.rate(w.stage.down) + "    ↑ " + w.stage.rate(w.stage.up) : w.active ? L.t("Сигнал ") + Math.round(w.strength) + "%" : !w.stage.managed && !w.stage.iwd ? L.t("Натисни кнопку, щоб увімкнути") : "" }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 378; spacing: 10
            Round { icon: "restart"; onClicked: { turn += 360; w.stage.rescan() } }
            Round { visible: !w.cable; on: w.stage.powered; width: 76; icon: "power"; onClicked: w.stage.power() }
        }
    }

    // ── права частина: мережі ──
    Item {
        id: right
        x: 322; width: 558; height: 440

        Rectangle {
            width: 396; height: 40; radius: 20; color: Theme.fade(0.06)
            Rectangle {
                x: 3 + w.page * w.tabW; y: 3; width: w.tabW; height: 34; radius: 17; color: w.cfg.color1
                Behavior on x { NumberAnimation { duration: w.cfg.animationMs * Load.k; easing.type: Load.back } }
            }
            Repeater {
                model: w.tabs
                Item {
                    id: tab
                    required property string modelData
                    required property int index
                    x: 3 + index * w.tabW; width: w.tabW; height: 40
                    T { anchors.centerIn: parent; text: tab.modelData; font.bold: w.page === tab.index; color: w.page === tab.index ? Theme.bg : Theme.text }
                    MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); w.page = tab.index } }
                }
            }
        }
        Rectangle {
            anchors.right: parent.right; width: 90; height: 40; radius: 20
            color: Theme.fade(bm.containsMouse ? 0.18 : 0.08)
            T { anchors.centerIn: parent; text: L.t("Назад") }
            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); w.stage.back() } }
        }

        Item {
            y: 52; width: 558; height: 388; clip: true
            opacity: w.page === 0 ? 1 : 0
            visible: opacity > 0
            enabled: w.page === 0
            transform: Translate {
                x: (0 - w.page) * 40
                Behavior on x { NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
        T { anchors.centerIn: parent; visible: w.cable; opacity: 0.6; horizontalAlignment: Text.AlignHCenter; text: L.t("На цьому ПК немає Wi-Fi адаптера.") }
        ListView {
            visible: !w.cable
            width: parent.width; height: 388; clip: true; spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: w.shown
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool on: modelData.connected
                readonly property bool asking: w.stage.asking === modelData.name
                readonly property bool failed: w.wrong === modelData.name
                property real hold: 0
                property real phase: 0
                readonly property real k: Math.max(0, Math.min(1, w.arrive * 2 - index * 0.14))
                width: ListView.view.width; height: asking ? 110 : 58; radius: 20
                color: Theme.fade(rm.containsMouse ? 0.13 : 0.06)
                border { width: failed || on ? 1.5 : 0; color: failed ? "#ff5d6c" : w.cfg.color1 }
                opacity: k
                transform: Translate { x: (1 - row.k) * 60 }
                scale: 1 - 0.025 * Math.min(1, hold * 4)
                Behavior on height { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
                Behavior on color { ColorAnimation { duration: 180 * Load.k } }

                NumberAnimation on phase { from: 0; to: 6.2832; duration: 900; loops: Animation.Infinite; running: row.hold > 0 }
                onHoldChanged: water.requestPaint()
                onPhaseChanged: water.requestPaint()
                Canvas {
                    id: water
                    width: parent.width; height: 58
                    onPaint: {
                        const c = getContext("2d")
                        c.reset()
                        if (row.hold <= 0) return
                        c.beginPath(); c.roundedRect(0, 0, width, height, 20, 20); c.clip()
                        const top = height - (height + 14) * row.hold
                        const layer = (shift, alpha) => {
                            c.globalAlpha = alpha
                            c.fillStyle = w.cfg.color1
                            c.beginPath(); c.moveTo(0, height)
                            for (let px = 0; px <= width + 4; px += 4) c.lineTo(px, top + 7 + Math.sin(px / 28 + row.phase + shift) * 5)
                            c.lineTo(width, height); c.fill()
                        }
                        layer(2.2, 0.4); layer(0, 1)
                    }
                }
                NumberAnimation { id: fill; target: row; property: "hold"; to: 1; duration: 1200 * (1 - row.hold); easing.type: Easing.InOutSine
                    onFinished: if (row.hold >= 1) { const n = row.modelData; row.hold = 0; w.pick(n); w.holding = false } }
                SequentialAnimation { id: drain
                    NumberAnimation { target: row; property: "hold"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                    ScriptAction { script: w.holding = false } }
                MouseArea {
                    id: rm
                    width: parent.width; height: 58; hoverEnabled: true; enabled: !w.busy && !row.asking
                    preventStealing: row.hold > 0.1
                    onPressed: { w.holding = true; drain.stop(); fill.restart() }
                    onReleased: if (fill.running) { fill.stop(); drain.restart() }
                    onCanceled: { fill.stop(); drain.restart() }
                }

                Arcs { x: 18; y: 15; live: row.on || rm.containsMouse; scale: rm.containsMouse ? 1.18 : 1; Behavior on scale { NumberAnimation { duration: 250 * Load.k; easing.type: Load.back } }
                    level: row.modelData.signal; tint: row.hold > 0.55 ? Theme.bg : row.on ? w.cfg.color1 : Theme.text }
                T { x: 62; y: 11; width: 380; text: row.modelData.name; font { pixelSize: 14; bold: true } color: row.hold > 0.6 ? Theme.bg : Theme.text }
                T { x: 62; y: 32; font.pixelSize: 11; color: row.hold > 0.3 ? Theme.bg : Theme.text; opacity: row.hold > 0.3 ? 1 : 0.55
                    text: row.hold > 0 ? L.t("Тримай…") : row.on ? L.t("Під’єднано · затисни, щоб відключити") : row.modelData.secure ? L.t("З паролем") : L.t("Відкрита") }
                Icon { anchors.right: parent.right; anchors.rightMargin: 18; y: 19; visible: row.modelData.secure; rotation: rm.containsMouse ? -12 : 0; Behavior on rotation { NumberAnimation { duration: 300 * Load.k; easing.type: Load.back } }
                    name: "lock"; tint: row.hold > 0.55 ? Theme.bg : row.on ? w.cfg.color1 : Theme.fade(0.6) }

                Rectangle {
                    x: 10; y: 60; width: parent.width - 20; height: 40; radius: 20; visible: row.asking
                    color: Theme.fade(0.08); border { width: 1; color: row.failed ? "#ff5d6c" : w.cfg.color1 }
                    TextInput {
                        font.family: Theme.face
                        KeySound {}
                        id: pw
                        anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
                        verticalAlignment: TextInput.AlignVCenter; clip: true; echoMode: TextInput.Password; color: Theme.text; font.pixelSize: 14
                        onVisibleChanged: { text = ""; if (visible) forceActiveFocus() }
                        Component.onCompleted: if (row.asking) forceActiveFocus()
                        Keys.onEscapePressed: w.stage.asking = ""
                        onAccepted: w.join(row.modelData.name, text)
                        T { anchors.verticalCenter: parent.verticalCenter; visible: !pw.text; opacity: 0.5; text: L.t("Пароль, потім Enter") }
                    }
                }
            }
        }
        }

        VpnPane {
            y: 52; width: 558; height: 388
            cfg: w.cfg; vpn: w.stage.vpn; shown: w.visible && w.page === 3
            opacity: w.page === 3 ? 1 : 0; visible: opacity > 0; enabled: w.page === 3
            transform: Translate { x: (3 - w.page) * 40; Behavior on x { NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } } }
            Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
        }
        Item {
            y: 52; width: 558; height: 388; clip: true
            opacity: w.page === 1 ? 1 : 0
            visible: opacity > 0
            enabled: w.page === 1
            transform: Translate {
                x: (1 - w.page) * 40
                Behavior on x { NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
            Row {
                spacing: 8
                Repeater {
                    model: [[L.t("Завантаження"), "down"], [L.t("Віддача"), "up"]]
                    Card {
                        id: big
                        required property var modelData
                        cfg: w.cfg; width: 275; height: 110
                        T { x: 18; y: 16; text: big.modelData[0]; opacity: 0.6 }
                        T { x: 18; y: 42
                            property real v: w.stage[big.modelData[1]]
                            Behavior on v { NumberAnimation { duration: 800 * Load.k; easing.type: Easing.OutCubic } }
                            text: w.stage.rate(v); font { pixelSize: 34; bold: true } color: w.cfg.color1 }
                    }
                }
            }
            Card {
                id: graph
                cfg: w.cfg; y: 118; width: 558; height: 270
                T { x: 18; y: 14; text: L.t("Остання хвилина"); font.bold: true }
                T { anchors.right: parent.right; anchors.rightMargin: 18; y: 14; opacity: 0.6; text: L.t("пік ") + w.stage.rate(Math.max(...w.stage.hist)) }
                Repeater {
                    model: 60
                    Rectangle {
                        required property int index
                        x: 15 + index * 8.8; width: 5; radius: 2.5; antialiasing: true
                        property real grow: w.page === 1 ? 1 : 0
                        Behavior on grow { NumberAnimation { duration: 250 + index * 10; easing.type: Easing.OutCubic } }
                        height: 5 + 195 * w.stage.hist[index] / w.peak * grow + 3 * Math.max(0, Math.sin(w.clock * 4 - index * 0.25))
                        y: 252 - height
                        color: w.cfg.color1; opacity: 0.35 + 0.65 * index / 59
                        Behavior on height { NumberAnimation { duration: 600 * Load.k; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }

        Item {
            y: 52; width: 558; height: 388; clip: true
            opacity: w.page === 2 ? 1 : 0
            visible: opacity > 0
            enabled: w.page === 2
            transform: Translate {
                x: (2 - w.page) * 40
                Behavior on x { NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
            Grid {
                columns: 2; spacing: 8
                Repeater {
                    model: [[L.t("Інтерфейс"), w.stage.net.iface], [L.t("IP-адреса"), w.stage.net.ip], [L.t("Роутер"), w.stage.net.gw], ["DNS", w.stage.net.dns],
                        [L.t("Швидкість лінка"), w.stage.net.link ? w.stage.net.link + L.t(" Мбіт/с") : ""], [L.t("Пінг до роутера"), w.stage.net.ping ? w.stage.net.ping + L.t(" мс") : ""],
                        [L.t("Отримано"), w.stage.size(w.stage.got)], [L.t("Надіслано"), w.stage.size(w.stage.gave)]]
                    Rectangle {
                        id: info
                        required property var modelData
                        required property int index
                        width: 275; height: 91; radius: 20
                        opacity: w.page === 2 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 200 + index * 60 } }
                        transform: Translate {
                            y: w.page === 2 ? 0 : 24
                            Behavior on y { NumberAnimation { duration: 260 + info.index * 55; easing.type: Load.back } }
                        }
                        color: Theme.fade(im.containsMouse ? 0.12 : 0.06)
                        scale: im.pressed ? 0.95 : 1
                        Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                        Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
                        T { x: 18; y: 18; text: info.modelData[0]; opacity: 0.6; font.pixelSize: 12 }
                        T { x: 18; y: 44; width: 240; text: info.modelData[1] || L.t("немає"); font { pixelSize: 19; bold: true } }
                        MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; onClicked: Quickshell.execDetached(["wl-copy", info.modelData[1]]) }
                    }
                }
            }
        }
    }
}
