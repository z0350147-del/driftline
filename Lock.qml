import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

Scope {
    id: root
    property var cfg
    property var s
    property var h
    property string typed: ""
    property string error: ""
    property bool open: false
    property bool leaving: false
    property bool caps: false
    property bool testing: false
    property bool peek: false
    property int tries: 0
    property int left: 0
    signal keyHit(real power)
    // свій стан: session.locked не сповіщає, коли замок знято
    property bool locked: false
    function free() { session.locked = false; locked = false }

    readonly property color a: cfg.color1
    readonly property color b: Qt.hsla(((a.hslHue < 0 ? 0 : a.hslHue) + 0.7) % 1, 0.7, 0.72, 1)
    readonly property string user: cfg.nick || Quickshell.env("USER")
    readonly property string pic: cfg.lockWall || cfg.wallpaper
    readonly property string avatar: "file://" + encodeURI(cfg.avatar || Quickshell.env("HOME") + "/.face")
    readonly property string lang: s.layout.startsWith("Uk") ? "Українська" : s.layout.startsWith("En") ? "English" : s.layout.startsWith("Ru") ? "Русский" : s.layout
    readonly property string greeting: {
        const h = s.now.getHours()
        return (h < 5 || h >= 23 ? L.t("Доброї ночі") : h < 12 ? L.t("Доброго ранку") : h < 18 ? L.t("Добрий день") : L.t("Добрий вечір")) + ", " + user
    }
    readonly property string hint: leaving ? L.t("Вітаю назад!")
        : pam.active ? L.t("Перевіряю пароль…")
        : error ? (tries >= 3 ? L.t("Уже ") + tries + L.t(" помилки: Arch міг заблокувати вхід на 10 хвилин") : L.t("Не той пароль. Перевір мову клавіатури й спробуй ще"))
        : typed ? L.t("Enter: увійти    Esc: назад")
        : L.t("Введи пароль від системи")

    function lock() { testing = false; typed = ""; error = ""; open = false; leaving = false; peek = false; tries = 0; session.locked = true; locked = true }
    function submit() { if (typed && !pam.active && !leaving) { error = ""; peek = false; pam.start() } }
    function back() { open = false; typed = ""; error = ""; peek = false }
    IpcHandler { target: "lock"; function lock(): void { root.lock() } }
    PamContext {
        id: pam
        config: "login"
        onPamMessage: if (responseRequired) respond(root.typed)
        onCompleted: result => {
            root.typed = ""
            if (result === PamResult.Success) { root.leaving = true; bye.start() }
            else { root.tries++; root.error = L.t("Неправильний пароль") }
        }
    }
    Timer { interval: 40000; running: root.testing && root.locked; onTriggered: root.free() }
    Timer { interval: 1000; repeat: true; running: root.testing && root.locked; onTriggered: root.left = Math.max(0, root.left - 1) }
    Timer { id: bye; interval: 850; onTriggered: root.free() }
    Timer { interval: 30000; running: root.open && !root.typed && !pam.active; onTriggered: root.back() }
    Process {
        id: led
        command: ["sh", "-c", "cat /sys/class/leds/*capslock/brightness 2>/dev/null | grep -c '^1'"]
        stdout: StdioCollector { onStreamFinished: root.caps = Number(text) > 0 }
    }
    Timer { interval: 600; repeat: true; running: root.locked && root.open; onTriggered: led.running = true }


    WlSessionLock {
        id: session
        WlSessionLockSurface {
            color: "#000000"
            Item {
                id: page
                anchors.fill: parent
                property real k: root.open ? 1 : 0
                Behavior on k { NumberAnimation { duration: 750; easing.type: Easing.OutExpo } }
                property real intro: 0
                NumberAnimation on intro { from: 0; to: 1; duration: 1200; easing.type: Easing.OutExpo }
                property real out: root.leaving ? 1 : 0
                Behavior on out { NumberAnimation { duration: 800; easing.type: Easing.InOutCubic } }
                // усе, крім шпалери, зникає при розблокуванні
                readonly property real ui: intro * Math.max(0, 1 - out * 1.5)
                property real mx: 0
                property real my: 0
                Behavior on mx { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                Behavior on my { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

                Connections { target: root; function onKeyHit(power) { thread.pluck(power) } }

                // шпалера: на початку й у кінці така сама, як на столі, тому перехід без стрибка
                Image { id: bg; anchors.fill: parent; visible: false; fillMode: Image.PreserveAspectCrop; source: root.pic ? "file://" + encodeURI(root.pic) : "" }
                MultiEffect {
                    anchors.fill: parent; source: bg; autoPaddingEnabled: false
                    blurEnabled: true; blurMax: 64; blur: page.k * (1 - page.out) * (root.cfg.lockBlur ?? 0.8)
                    brightness: -0.18 * page.k * (1 - page.out)
                    saturation: 0.15 * page.k * (1 - page.out)
                    scale: 1 + (0.03 + 0.06 * page.k) * page.intro * (1 - page.out)
                    transform: Translate { x: -page.mx * 0.012 * page.intro * (1 - page.out); y: -page.my * 0.012 * page.intro * (1 - page.out) }
                }
                Rectangle {
                    anchors.fill: parent; opacity: page.intro * (1 - page.out)
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#8c0d0b14" }
                        GradientStop { position: 0.4; color: "#330d0b14" }
                        GradientStop { position: 1; color: "#bf0d0b14" }
                    }
                }
                Rectangle { anchors.fill: parent; color: "#0d0b14"; opacity: 0.35 * page.k * (1 - page.out) }

                MouseArea {
                    anchors.fill: parent; hoverEnabled: true
                    onPositionChanged: e => { page.mx = e.x - width / 2; page.my = e.y - height / 2 }
                    onClicked: { root.open = true; input.forceActiveFocus() }
                }

                // поле вводу завжди активне, його не видно
                TextInput {
                    KeySound {}
                    id: input
                    width: 1; height: 1; opacity: 0; focus: true; enabled: !root.leaving
                    echoMode: TextInput.Password
                    text: root.typed
                    property int was: 0
                    onTextChanged: { if (text.length !== was) root.keyHit(text.length > was ? 0.45 : 0.25); was = text.length }
                    onTextEdited: { root.typed = text; root.error = ""; root.open = true }
                    onAccepted: root.submit()
                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) { root.back(); e.accepted = true }
                        else if (!root.open) { root.open = true; root.keyHit(0.8); if (e.key === Qt.Key_Return || e.key === Qt.Key_Space) e.accepted = true }
                    }
                    Component.onCompleted: forceActiveFocus()
                }

                // ── острів стану вгорі ──
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -50 + 66 * page.intro
                    width: state_.implicitWidth + 84; height: 42; radius: 21; color: "#000000"; clip: true
                    Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                    Item {
                        x: 20; y: 9; width: 18; height: 24
                        Rectangle {
                            x: 3 + (root.leaving ? 8 : 0); y: root.leaving ? 0 : 3; width: 12; height: 16; radius: 6
                            color: "transparent"; border { width: 2.5; color: "#ffffff" }
                            Behavior on x { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }
                            Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }
                        }
                        Rectangle { y: 11; width: 18; height: 13; radius: 4; color: root.leaving ? "#6ee7a8" : root.error ? "#ff5a6a" : "#ffffff" }
                    }
                    LockText {
                        id: state_
                        anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter
                        text: root.leaving ? L.t("Відчинено") : root.testing ? L.t("Тест: зніметься через ") + root.left + L.t(" с") : L.t("Заблоковано")
                        font.bold: true
                    }
                }

                // ── дата й годинник ──
                LockText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: page.height * 0.165 * (1 - page.k) + 76 * page.k - 80 * page.out
                    opacity: page.ui * (root.cfg.lockClock === false ? page.k : 1)
                    readonly property string day: L.loc.toString(root.s.now, "dddd, d MMMM")
                    text: day.charAt(0).toUpperCase() + day.slice(1) + "  ·  " + root.s.temp
                    font { pixelSize: 30; weight: Font.DemiBold; letterSpacing: 1 }
                    scale: 1 - 0.4 * page.k
                }
                Row {
                    id: clock
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: page.height * 0.205 * (1 - page.k) + 100 * page.k + 50 * (1 - page.intro) - 80 * page.out
                    opacity: page.ui * (root.cfg.lockClock === false ? page.k : 1)
                    scale: 1 - 0.64 * page.k; transformOrigin: Item.Top
                    readonly property string hm: Qt.formatTime(root.s.now, "HHmm")
                    LockDigit { ch: clock.hm.charAt(0) }
                    LockDigit { ch: clock.hm.charAt(1) }
                    Item {
                        width: 70; height: 264
                        Repeater {
                            model: 2
                            Rectangle {
                                required property int index
                                x: 25; y: 100 + index * 70; width: 20; height: 20; radius: 10
                                color: index ? root.b : root.a
                                SequentialAnimation on opacity {
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                    LockDigit { ch: clock.hm.charAt(2) }
                    LockDigit { ch: clock.hm.charAt(3) }
                }

                // ── нитка ──
                LockLine {
                    id: thread
                    readonly property real center: page.height * (0.72 - 0.1 * page.k)
                    width: page.width; height: 240
                    y: center - height / 2
                    c1: root.leaving ? "#6ee7a8" : root.error ? "#ff5a6a" : root.a
                    c2: root.leaving ? "#6ee7a8" : root.error ? "#ff8a5a" : root.b
                    Behavior on c1 { ColorAnimation { duration: 300 } }
                    Behavior on c2 { ColorAnimation { duration: 300 } }
                    flat: 290 * page.k * (1 - page.out)
                    amp: (1 + 1.4 * page.out) * page.intro
                    busy: pam.active
                    opacity: page.intro * (1 - Math.max(0, page.out - 0.5) * 2)
                }

                // ── підказка на першому екрані ──
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: page.height * 0.72 + 62 + 30 * page.k
                    opacity: page.ui * Math.max(0, 1 - page.k * 2); spacing: 6
                    LockText {
                        id: up
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "⌃"; font.pixelSize: 24
                        transform: Translate { id: hop }
                        SequentialAnimation {
                            running: true; loops: Animation.Infinite
                            NumberAnimation { target: hop; property: "y"; to: -9; duration: 500; easing.type: Easing.OutQuad }
                            NumberAnimation { target: hop; property: "y"; to: 0; duration: 700; easing.type: Easing.OutBounce }
                            PauseAnimation { duration: 500 }
                        }
                    }
                    LockText { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Натисни будь-яку клавішу або клікни"); font { pixelSize: 17; letterSpacing: 0.5 } }
                }

                // ── віджети: ховаються, коли вводиш пароль ──
                WidgetBoard {
                    width: page.width; height: page.height
                    cfg: root.cfg; s: root.s; h: root.h; list: root.cfg.lockWidgets; live: opacity > 0
                    opacity: page.ui * Math.max(0, 1 - page.k * 1.6); visible: opacity > 0.01
                    scale: 1 + 0.05 * page.k
                }

                // ── аватар на орбітах лого ──
                Item {
                    id: halo
                    width: 380; height: 380
                    x: (page.width - width) / 2
                    y: page.height * 0.37 - height / 2 + 90 * (1 - page.k) - 140 * page.out
                    opacity: page.k * page.ui; visible: opacity > 0.01
                    scale: 0.5 + 0.5 * page.k
                    transform: Translate { id: nod }
                    SequentialAnimation {
                        running: root.error !== ""; loops: 2
                        NumberAnimation { target: nod; property: "x"; to: -16; duration: 60 }
                        NumberAnimation { target: nod; property: "x"; to: 16; duration: 90 }
                        NumberAnimation { target: nod; property: "x"; to: 0; duration: 60 }
                    }
                    Orbits { anchors.fill: parent; c1: root.a; c2: root.b }
                    ClippingRectangle {
                        anchors.centerIn: parent; width: 148; height: 148; radius: 74; color: "#1a1426"
                        LockText { anchors.centerIn: parent; text: root.user.charAt(0).toUpperCase(); font { pixelSize: 60; weight: Font.Light } visible: face.status !== Image.Ready }
                        Image { id: face; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: root.avatar; sourceSize.width: 400 }
                    }
                    Shape {
                        id: spin
                        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            fillColor: "transparent"; strokeWidth: 4; capStyle: ShapePath.RoundCap
                            strokeColor: root.leaving ? "#6ee7a8" : root.error ? "#ff5a6a" : pam.active ? "#ffffff" : root.a
                            PathAngleArc {
                                centerX: 190; centerY: 190; radiusX: 81; radiusY: 81; startAngle: -90
                                sweepAngle: pam.active ? 80 : 360
                                Behavior on sweepAngle { NumberAnimation { duration: 300 } }
                            }
                        }
                        RotationAnimation on rotation { running: pam.active; loops: Animation.Infinite; from: 0; to: 360; duration: 800; onStopped: spin.rotation = 0 }
                    }
                }
                // спалах при вдалому вході
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: page.height * 0.37 - height / 2
                    width: 160 + 1500 * page.out; height: width; radius: width / 2
                    color: "transparent"; border { width: 3; color: "#6ee7a8" }
                    opacity: root.leaving ? (1 - page.out) * 0.9 : 0; visible: opacity > 0
                }

                // ── привітання, букви вилітають по черзі ──
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: page.height * 0.49 - 60 * page.out
                    opacity: page.ui; visible: page.k > 0.01
                    Repeater {
                        model: root.greeting.split("")
                        LockText {
                            id: letter
                            required property string modelData
                            required property int index
                            property real p: root.open ? 1 : 0
                            Behavior on p { SequentialAnimation {
                                PauseAnimation { duration: root.open ? 120 + letter.index * 22 : 0 }
                                NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
                            } }
                            text: modelData; font { pixelSize: 30; weight: Font.DemiBold }
                            opacity: Math.max(0, Math.min(1, p))
                            transform: Translate { y: (1 - letter.p) * 22 }
                        }
                    }
                }
                LockText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: page.height * 0.49 + 46
                    visible: !!root.cfg.tag; text: root.cfg.tag ?? ""; opacity: 0.6 * page.k * page.ui
                }

                // ── поле пароля: скляна капсула, нитка проходить крізь неї ──
                Rectangle {
                    id: capsule
                    width: 560 * (0.35 + 0.65 * page.k); height: 80; radius: 40
                    x: (page.width - width) / 2
                    y: thread.center - height / 2
                    opacity: page.k * page.ui; visible: opacity > 0.01
                    color: "#a60d0b14"
                    border { width: 1.5; color: root.error ? "#ff5a6a" : root.typed ? root.a : "#40ffffff" }
                    Behavior on border.color { ColorAnimation { duration: 250 } }
                    transform: Translate { id: shake }
                    SequentialAnimation {
                        running: root.error !== ""; loops: 3
                        NumberAnimation { target: shake; property: "x"; to: 16; duration: 50 }
                        NumberAnimation { target: shake; property: "x"; to: -16; duration: 50 }
                        NumberAnimation { target: shake; property: "x"; to: 0; duration: 50 }
                    }
                    MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }

                    // тримай око, щоб побачити пароль
                    Rectangle {
                        x: 12; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 28
                        color: root.peek ? root.a : eye.containsMouse ? "#2bffffff" : "#14ffffff"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Icon { anchors.centerIn: parent; width: 24; height: 24; name: "eye"; tint: root.peek ? "#141019" : "#ffffff" }
                        MouseArea { id: eye; anchors.fill: parent; hoverEnabled: true; onPressed: root.peek = true; onReleased: root.peek = false; onCanceled: root.peek = false }
                    }

                    Item {
                        id: beads
                        x: 82; width: parent.width - 164; height: parent.height; clip: true
                        readonly property int count: Math.min(root.typed.length, 32)
                        readonly property real step: Math.min(26, (width - 16) / Math.max(1, count))
                        readonly property real start: (width - count * step) / 2
                        Repeater {
                            model: 32
                            Rectangle {
                                id: bead
                                required property int index
                                readonly property bool on: index < beads.count
                                readonly property real mixAt: beads.count > 1 ? Math.min(1, index / (beads.count - 1)) : 0
                                width: Math.max(6, Math.min(16, beads.step - 4)); height: width; radius: width / 2
                                color: Qt.rgba(root.a.r + (root.b.r - root.a.r) * mixAt, root.a.g + (root.b.g - root.a.g) * mixAt, root.a.b + (root.b.b - root.a.b) * mixAt, 1)
                                border { width: 2; color: "#ffffff" }
                                x: beads.start + index * beads.step + (beads.step - width) / 2
                                y: (beads.height - height) / 2 + (on ? 0 : -30)
                                opacity: on && !root.peek ? 1 : 0; scale: on ? 1 : 0.2
                                Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                Behavior on y { NumberAnimation { duration: 420; easing.type: Easing.OutBounce } }
                                Behavior on opacity { NumberAnimation { duration: 140 } }
                                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                                // хвиля від щойно набраного символу
                                Rectangle {
                                    id: ripple
                                    anchors.centerIn: parent; width: parent.width; height: width; radius: width / 2
                                    color: "transparent"; border { width: 2; color: bead.color }
                                    opacity: 0
                                    ParallelAnimation {
                                        id: wave
                                        NumberAnimation { target: ripple; property: "scale"; from: 1; to: 3.2; duration: 450; easing.type: Easing.OutCubic }
                                        NumberAnimation { target: ripple; property: "opacity"; from: 0.9; to: 0; duration: 450 }
                                    }
                                }
                                onOnChanged: if (on) wave.restart()
                            }
                        }
                        LockText {
                            anchors.centerIn: parent; visible: root.peek; text: root.typed
                            width: Math.min(implicitWidth, parent.width); elide: Text.ElideLeft; font { pixelSize: 22; letterSpacing: 2 }
                        }
                        // курсор: видно, що можна писати
                        Rectangle {
                            x: beads.count ? beads.start + beads.count * beads.step + 2 : beads.width / 2 - 48
                            anchors.verticalCenter: parent.verticalCenter; width: 2; height: 26; radius: 1
                            color: root.a; visible: !root.peek && !pam.active && !root.leaving
                            Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                            SequentialAnimation on opacity {
                                loops: Animation.Infinite
                                PauseAnimation { duration: 450 }
                                NumberAnimation { to: 0; duration: 150 }
                                PauseAnimation { duration: 300 }
                                NumberAnimation { to: 1; duration: 150 }
                            }
                        }
                        LockText { anchors.centerIn: parent; visible: !root.typed; text: L.t("Пароль"); opacity: 0.5; font.pixelSize: 18 }
                    }

                    Rectangle {
                        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        width: 56; height: 56; radius: 28
                        color: root.leaving ? "#6ee7a8" : root.typed ? root.a : "#14ffffff"
                        Behavior on color { ColorAnimation { duration: 220 } }
                        scale: go.pressed ? 0.88 : root.typed && go.containsMouse ? 1.1 : 1
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                        Icon { anchors.centerIn: parent; width: 26; height: 26; name: "arrow"; tint: root.typed || root.leaving ? "#141019" : "#ffffff" }
                        MouseArea { id: go; anchors.fill: parent; hoverEnabled: true; onClicked: root.submit() }
                    }
                }

                // ── що відбувається і що робити ──
                LockText {
                    id: tip
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: thread.center + 60
                    opacity: page.k * page.ui; visible: opacity > 0.01
                    text: root.hint
                    color: root.error ? "#ff8b96" : root.leaving ? "#6ee7a8" : "#ffffff"
                    font { pixelSize: 16; weight: Font.Medium }
                    transform: Translate { id: rise }
                    onTextChanged: swap.restart()
                    ParallelAnimation {
                        id: swap
                        NumberAnimation { target: rise; property: "y"; from: 14; to: 0; duration: 320; easing.type: Easing.OutBack }
                        NumberAnimation { target: tip; property: "scale"; from: 0.92; to: 1; duration: 320; easing.type: Easing.OutCubic }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: thread.center + 100 + 30 * (1 - page.k)
                    spacing: 10; opacity: page.k * page.ui; visible: opacity > 0.01
                    Rectangle {
                        id: chip
                        width: chipRow.implicitWidth + 32; height: 40; radius: 20
                        color: kb.containsMouse ? "#d92a2438" : "#b30d0b14"; border { width: 1; color: "#33ffffff" }
                        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                        transform: Scale { id: flip; origin.y: 20 }
                        NumberAnimation { id: turn; target: flip; property: "yScale"; from: 0; to: 1; duration: 340; easing.type: Easing.OutBack }
                        Connections { target: root; function onLangChanged() { turn.restart() } }
                        Row {
                            id: chipRow; anchors.centerIn: parent; spacing: 9
                            Icon { anchors.verticalCenter: parent.verticalCenter; name: "keys"; tint: root.a }
                            LockText { anchors.verticalCenter: parent.verticalCenter; text: root.lang; font.bold: true }
                        }
                        MouseArea { id: kb; anchors.fill: parent; hoverEnabled: true; onClicked: { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); input.forceActiveFocus() } }
                    }
                    Rectangle {
                        width: root.caps ? warn.implicitWidth + 32 : 0; height: 40; radius: 20; color: "#ffcf5c"; clip: true
                        visible: width > 1
                        Behavior on width { NumberAnimation { duration: 360; easing.type: Easing.OutBack } }
                        LockText { id: warn; anchors.centerIn: parent; text: L.t("Caps Lock увімкнено"); color: "#141019"; font.bold: true }
                    }
                }

                // ── музика зліва знизу ──
                Rectangle {
                    x: 28; y: page.height - height - 28 + 160 * (1 - page.intro) + 160 * page.out
                    width: 390; height: 96; radius: 28
                    color: "#b30d0b14"; border { width: 1; color: "#26ffffff" }
                    visible: !!root.s.player && !(root.cfg.lockWidgets ?? []).some(o => o.type === "player")
                    ClippingRectangle {
                        x: 14; y: 14; width: 68; height: 68; radius: root.s.player?.isPlaying ? 34 : 18; color: "#2a2138"
                        Behavior on radius { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }
                        Icon { anchors.centerIn: parent; width: 28; height: 28; name: "note"; tint: root.a }
                        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: root.s.player?.trackArtUrl ?? "" }
                    }
                    LockText { x: 98; y: 16; width: 274; elide: Text.ElideRight; text: root.s.player?.trackTitle || L.t("Без назви"); font.bold: true }
                    LockText { x: 98; y: 36; width: 274; elide: Text.ElideRight; text: root.s.player?.trackArtist ?? ""; opacity: 0.65; font.pixelSize: 12 }
                    Row {
                        x: 92; y: 56; spacing: 6
                        Repeater {
                            model: ["prev", "play", "next"]
                            Rectangle {
                                required property string modelData
                                width: 34; height: 30; radius: 15
                                color: pb.containsMouse ? "#2bffffff" : "transparent"
                                scale: pb.pressed ? 0.8 : 1
                                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                                Icon { anchors.centerIn: parent; width: 18; height: 18; tint: "#ffffff"; name: parent.modelData === "play" && root.s.player?.isPlaying ? "pause" : parent.modelData }
                                MouseArea {
                                    id: pb; anchors.fill: parent; hoverEnabled: true
                                    onClicked: {
                                        const p = root.s.player
                                        if (parent.modelData === "prev") p?.previous(); else if (parent.modelData === "next") p?.next(); else p?.togglePlaying()
                                        input.forceActiveFocus()
                                    }
                                }
                            }
                        }
                    }
                }

                // ── живлення справа знизу ──
                Column {
                    x: page.width - width - 20
                    y: page.height - height - 16 + 160 * (1 - page.intro) + 160 * page.out
                    spacing: 6
                    LockText { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Затисни, щоб спрацювало"); font.pixelSize: 11; opacity: 0.5 }
                    Row {
                        spacing: 8
                        LockHold { label: L.t("Сон"); icon: "moon"; tint: root.a; cmd: ["systemctl", "suspend"] }
                        LockHold { label: L.t("Перезапуск"); icon: "restart"; tint: "#ffcf5c"; cmd: ["systemctl", "reboot"] }
                        LockHold { label: L.t("Вимкнути"); icon: "power"; tint: "#ff5a6a"; cmd: ["systemctl", "poweroff"] }
                    }
                }
            }
        }
    }
}
