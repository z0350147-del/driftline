import QtQuick
import QtQuick.Effects

// вікно входу Driftline для SDDM: той самий вигляд, що й екран блокування
Rectangle {
    id: r
    width: 1920; height: 1080; color: config.background || "#140f24"
    // панель масштабує себе сама, а SDDM ні: рахуємо від висоти екрана
    readonly property real k: Math.max(0.6, Math.min(height / 1080, width / 1280))
    readonly property color own: config.accent || "#d3b0ff"
    readonly property color own2: config.accent2 || own
    // на білому світлий акцент губиться: беремо той самий відтінок темнішим
    function deep(c) { return Qt.hsla(Math.max(0, c.hslHue), Math.min(0.62, c.hslSaturation), Math.min(0.42, c.hslLightness), 1) }
    property bool light: config.light === "1"
    readonly property color accent: light ? deep(own) : own
    readonly property color accent2: light ? deep(own2) : own2
    readonly property color over: accent.r * 0.3 + accent.g * 0.59 + accent.b * 0.11 > 0.5 ? "#101014" : "#ffffff"
    readonly property color paper: light ? "#e6ffffff" : "#cc000000"
    readonly property color ink: light ? "#17131f" : "#ffffff"
    readonly property color wrong: light ? "#d0213a" : "#ff5a6a"
    readonly property bool here: typeof primaryScreen === "undefined" || primaryScreen
    readonly property string lang: (config.lang || Qt.locale().name).slice(0, 2)
    readonly property var words: ({
        uk: ["Пароль", "Не той пароль", "Вітаю", "Вимкнути", "Перезапустити", "Сон", "Увімкнено Caps Lock", "Ім’я", "Утримуй, щоб підтвердити", "Вимикаюсь", "Перезапускаюсь"],
        en: ["Password", "Wrong password", "Welcome", "Shut down", "Restart", "Sleep", "Caps Lock is on", "Name", "Hold to confirm", "Shutting down", "Restarting"],
        de: ["Passwort", "Falsches Passwort", "Willkommen", "Ausschalten", "Neu starten", "Ruhezustand", "Feststelltaste ist an", "Name", "Zum Bestätigen halten", "Wird ausgeschaltet", "Wird neu gestartet"],
        es: ["Contraseña", "Contraseña incorrecta", "Hola", "Apagar", "Reiniciar", "Suspender", "Bloq Mayús activado", "Nombre", "Mantén pulsado para confirmar", "Apagando", "Reiniciando"],
        pl: ["Hasło", "Złe hasło", "Witaj", "Wyłącz", "Uruchom ponownie", "Uśpij", "Caps Lock jest włączony", "Imię", "Przytrzymaj, aby potwierdzić", "Wyłączanie", "Ponowne uruchamianie"] })
    readonly property var t: words[lang] ?? words.en
    readonly property var loc: Qt.locale(words[lang] ? lang : "en")
    property date now: new Date()
    property int user: Math.max(0, userModel.lastIndex)
    property int session: Math.max(0, sessionModel.lastIndex)
    property bool busy: false
    property bool good: false
    property bool bad: false
    property string told: ""
    readonly property var who: people.count ? people.itemAt(Math.min(user, people.count - 1)) : null
    readonly property string login: who ? who.login : asked.text
    FontLoader { id: big; source: "fonts/Unbounded.ttf" }
    FontLoader { id: small; source: "fonts/Onest-Regular.ttf" }
    FontLoader { source: "fonts/Onest-Bold.ttf" }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: { r.now = new Date(); if (!r.here) r.recall() } }

    // ── тема: вибір пам'ятаємо, на інших екранах підхоплюємо ──
    Loader { id: keep; source: "Keep.qml" }
    function recall() { if (!keep.item) return; keep.item.sync(); const v = String(keep.item.value("theme", "")); if (v) { light = v === "light"; want = light } }
    // want: що обрала людина, light: що вже намальовано. Передумала посеред хвилі: хвиля вертається назад у кнопку
    property bool want: light
    function flip() {
        want = !want
        if (keep.item) { keep.item.setValue("theme", want ? "light" : "dark"); keep.item.sync() }
        if (soft) { light = want; return }
        if (cover.wait) { cover.wait = false; late.stop(); return }
        if (sweep.running) { wash(want === light); return }
        cover.ring = cover.far; cover.wait = true; shot.scheduleUpdate(); late.restart()
    }
    function turn() { if (!cover.wait) return; cover.wait = false; late.stop(); cover.ring = 0; light = want; wash(true) }
    function wash(out) { sweep.stop(); sweep.from = cover.ring; sweep.to = out ? cover.far : 0; sweep.duration = Math.max(420, 950 * Math.abs(sweep.to - cover.ring) / cover.far); sweep.start() }
    Timer { id: late; interval: 300; onTriggered: r.turn() }

    // ── живлення ──
    property string leaving: ""
    function act(what) {
        power.shut()
        if (what === "sleep") { sddm.suspend(); return }
        leaving = what; gone.restart()
    }
    Timer { id: gone; interval: 900; onTriggered: { if (r.leaving === "off") sddm.powerOff(); else sddm.reboot(); stuck.restart() } }
    // система відмовила: повертаємо вхід
    Timer { id: stuck; interval: 15000; onTriggered: { r.leaving = ""; pass.forceActiveFocus() } }

    // без 3D-графіки немає ні розмиття, ні заставки: показуємо просто
    readonly property bool soft: GraphicsInfo.api === GraphicsInfo.Software
    property real come: 0
    function show() { if (come === 0 && !coming.running) coming.start() }
    Timer { interval: 4000; running: true; onTriggered: r.show() }
    NumberAnimation { id: coming; target: r; property: "come"; from: 0; to: 1; duration: 1100; easing.type: Easing.OutCubic }
    function part(a) { return Math.max(0, Math.min(1, (come - a) / (1 - a))) }

    Item {
    id: scene
    anchors.fill: parent
    Rectangle { anchors.fill: parent; color: r.light ? Qt.tint(r.color, "#d9ffffff") : r.color }
    // ── шпалера ──
    Image { id: raw; anchors.fill: parent; source: config.wall ? Qt.resolvedUrl(config.wall) : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: r.width; visible: r.soft }
    MultiEffect { anchors.fill: parent; source: raw; autoPaddingEnabled: false; blurEnabled: Number(config.blur) > 0; blurMax: 64; blur: Number(config.blur) || 0; opacity: raw.status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 700 } }
        scale: r.good ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: 900; easing.type: Easing.InOutCubic } } }
    Rectangle { anchors.fill: parent; color: r.light ? "#ffffff" : "#0d0b14"; opacity: (r.light ? 0.55 : 0.45) * (Number(config.dim) >= 0 ? Number(config.dim) : 1) }


    Item {
        id: page
        width: r.width / r.k; height: r.height / r.k; scale: r.k; transformOrigin: Item.TopLeft
        opacity: r.good || r.leaving ? 0 : 1; enabled: !r.good && !r.leaving; Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.InCubic } }

        MouseArea { anchors.fill: parent; enabled: power.open || list.open; onClicked: { power.shut(); list.open = false; pass.forceActiveFocus() } }

        // ── час ──
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; y: page.height * 0.15 + 40 * (1 - r.part(0)); opacity: r.part(0); spacing: 4
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(r.now, config.clock === "12" ? "h:mm AP" : "HH:mm").replace(/ .*/, ""); color: r.ink; font { family: big.name; pixelSize: 148; weight: 700; letterSpacing: -2 } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; readonly property string d: r.loc.toString(r.now, "dddd, d MMMM"); text: d.charAt(0).toUpperCase() + d.slice(1); color: r.ink; opacity: 0.85; font { family: big.name; pixelSize: 24 } }
        }

        // ── хто і пароль ──
        Item {
            id: box
            visible: r.here
            anchors.horizontalCenter: parent.horizontalCenter; y: page.height * 0.53 + 60 * (1 - r.part(0.25)); width: 420; height: 330; opacity: r.part(0.25) * (power.open ? page.height < 1060 ? 0 : 0.25 : 1); Behavior on opacity { enabled: !coming.running; NumberAnimation { duration: 240 } }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
                Repeater {
                    id: people
                    model: userModel
                    Item {
                        id: man
                        required property int index
                        required property var model
                        readonly property string login: model.name
                        readonly property string full: model.realName || model.name
                        readonly property bool on: r.user === index
                        // на спільному комп'ютері всі в ряд, обраний більший
                        visible: people.count <= 6 || on
                        width: on ? 116 : 76; height: 116; Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                        Rectangle { id: disc; anchors.centerIn: parent; width: parent.width; height: width; radius: width / 2; color: r.paper; border { width: man.on ? 3 : 0; color: r.accent }
                            Text { anchors.centerIn: parent; visible: r.soft || pic.status !== Image.Ready; text: man.full.charAt(0).toUpperCase(); color: r.accent; font { family: big.name; pixelSize: disc.width * 0.38; weight: 700 } }
                            Image { id: pic; anchors { fill: parent; margins: 6 } source: config.faceOf === man.login ? Qt.resolvedUrl("face.png") : String(man.model.icon).indexOf("/faces/.face") < 0 ? man.model.icon : ""; sourceSize: Qt.size(240, 240); fillMode: Image.PreserveAspectCrop; visible: false; layer.enabled: true }
                            Rectangle { id: cut; anchors.fill: pic; radius: width / 2; visible: false; layer.enabled: true }
                            MultiEffect { anchors.fill: pic; source: pic; maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 1; visible: pic.status === Image.Ready } }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { r.user = man.index; pass.text = ""; pass.forceActiveFocus() } }
                    }
                }
            }
            Text { visible: !!r.who; anchors.horizontalCenter: parent.horizontalCenter; y: 130; width: 400; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: r.who ? r.who.full : ""; textFormat: Text.PlainText; color: r.ink; font { family: small.name; pixelSize: 22; bold: true } }
            // SDDM не показав людей: ім'я вводять руками
            Rectangle { visible: !r.who; anchors.horizontalCenter: parent.horizontalCenter; y: 112; width: 340; height: 50; radius: 25; color: r.paper
                TextInput { id: asked; x: 22; width: 296; anchors.verticalCenter: parent.verticalCenter; clip: true; color: r.ink; font { family: small.name; pixelSize: 16 } KeyNavigation.tab: pass; onAccepted: pass.forceActiveFocus()
                    Text { visible: !asked.text; text: r.t[7]; color: Qt.alpha(r.ink, 0.5); font: asked.font } } }

            Rectangle {
                id: pill
                property real push: 0
                x: (parent.width - width) / 2 + push; y: 178; width: r.busy && !r.bad ? 60 : 340; height: 60; radius: 30; color: r.light ? "#f2ffffff" : "#e6000000"
                border { width: 2; color: r.bad ? r.wrong : pass.activeFocus ? Qt.alpha(r.accent, 0.8) : Qt.alpha(r.ink, 0.15) } Behavior on border.color { enabled: cover.ring >= cover.far; ColorAnimation { duration: 200 } }
                Behavior on width { NumberAnimation { duration: 360; easing.type: Easing.InOutCubic } }
                SequentialAnimation { id: shake; loops: 1
                    NumberAnimation { target: pill; property: "push"; to: -12; duration: 60 } NumberAnimation { target: pill; property: "push"; to: 11; duration: 80 } NumberAnimation { target: pill; property: "push"; to: -7; duration: 70 } NumberAnimation { target: pill; property: "push"; to: 0; duration: 90; easing.type: Easing.OutCubic } }
                Text { visible: !pass.text && !r.busy; anchors.centerIn: parent; text: r.bad ? r.t[1] : r.t[0]; color: r.bad ? r.wrong : Qt.alpha(r.ink, 0.6); font { family: small.name; pixelSize: 16 } }
                // літер не показуємо: лише скільки їх
                Row {
                    id: dots
                    visible: !r.busy; anchors.centerIn: parent; spacing: Math.min(10, 220 / Math.max(1, pass.length) - 10)
                    Repeater { model: Math.min(pass.length, 24)
                        Rectangle { id: dot; required property int index; width: 12; height: 12; radius: [6, 3, 6, 2][index % 4]; rotation: index % 4 === 3 ? 45 : 0; readonly property real q: index / Math.max(1, Math.min(pass.length, 24) - 1)
                            color: Qt.rgba(r.accent.r + (r.accent2.r - r.accent.r) * q, r.accent.g + (r.accent2.g - r.accent.g) * q, r.accent.b + (r.accent2.b - r.accent.b) * q, 1)
                            NumberAnimation on scale { from: 0; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.4 } } }
                }
                Rectangle { visible: r.busy; anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: "transparent"; border { width: 3; color: Qt.alpha(r.ink, 0.2) }
                    Item { anchors.fill: parent; RotationAnimation on rotation { from: 0; to: 360; duration: 800; loops: Animation.Infinite; running: r.busy } Rectangle { x: 10; y: -2; width: 7; height: 7; radius: 3.5; color: r.accent } } }
                TextInput {
                    id: pass
                    anchors.fill: parent; opacity: 0; echoMode: TextInput.Password; maximumLength: 512; enabled: !r.busy; focus: true; activeFocusOnTab: true
                    onTextChanged: if (text) { r.bad = false; r.told = ""; power.shut(); veil.item?.skip() }
                    onAccepted: r.enter()
                    Keys.onEscapePressed: { text = ""; list.open = false; power.shut() }
                    Keys.onPressed: e => { if (!text && people.count > 1 && (e.key === Qt.Key_Left || e.key === Qt.Key_Right)) { r.user = (r.user + (e.key === Qt.Key_Right ? 1 : people.count - 1)) % people.count; e.accepted = true } }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: pass.forceActiveFocus() }
                Rectangle { visible: !r.busy; opacity: pass.text ? 1 : 0; x: parent.width - 52; y: 8; width: 44; height: 44; radius: 22; color: r.accent; scale: pass.text ? gm.pressed ? 0.9 : 1 : 0.5
                    Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                    Glyph { anchors.centerIn: parent; path: "M5 12 H19 M13 6 L19 12 L13 18"; tint: r.over }
                    MouseArea { id: gm; anchors.fill: parent; enabled: pass.text !== ""; cursorShape: Qt.PointingHandCursor; onClicked: r.enter() } }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 254; width: 520; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: r.told || (keyboard.capsLock ? r.t[6] : ""); color: r.told ? r.light ? r.wrong : "#ff8a96" : r.light ? "#8a5200" : "#ffd479"; font { family: small.name; pixelSize: 14 } }
        }

        // ── середовище й розкладка ──
        Row {
            visible: r.here; x: 32; y: page.height - 80 + 40 * (1 - r.part(0.5)); opacity: r.part(0.5); spacing: 10
            Round { id: ses; wide: true; face: small.name; accent: r.accent; paper: r.paper; ink: r.ink; over: r.over; path: "M3 5 H21 V16 H3 Z M8 20 H16 M12 16 V20"; label: names.count ? names.itemAt(Math.min(r.session, names.count - 1)).text_ : ""; visible: names.count > 0; onClicked: list.open = !list.open }
            Round { visible: keyboard.layouts.length > 1; wide: true; face: small.name; accent: r.accent; paper: r.paper; ink: r.ink; over: r.over; path: "M2.5 6 H21.5 V18 H2.5 Z M6 10 H6.1 M10 10 H10.1 M14 10 H14.1 M18 10 H18.1 M7.5 14.5 H16.5"; label: (keyboard.layouts[keyboard.currentLayout]?.shortName ?? "").toUpperCase(); onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length }
        }
        Repeater { id: names; model: sessionModel; Item { required property var model; readonly property string text_: model.name } }
        Rectangle {
            id: list
            property bool open: false
            visible: opacity > 0; opacity: open ? 1 : 0; scale: open ? 1 : 0.94; transformOrigin: Item.BottomLeft
            Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1 } }
            x: 32; y: page.height - 92 - height; width: 280; height: Math.min(360, col.height + 16); radius: 26; color: r.light ? "#f7ffffff" : "#f2000000"; clip: true
            Flickable { anchors { fill: parent; margins: 8 } contentHeight: col.height; clip: true
                Column { id: col; width: parent.width
                    Repeater { model: names.count
                        Rectangle { id: line; required property int index; width: col.width; height: 44; radius: 20; color: index === r.session ? r.accent : lm.containsMouse ? Qt.alpha(r.ink, 0.15) : "transparent"
                            Text { x: 16; width: parent.width - 32; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: names.itemAt(line.index)?.text_ ?? ""; textFormat: Text.PlainText; color: line.index === r.session ? r.over : r.ink; font { family: small.name; pixelSize: 14; bold: true } }
                            MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; enabled: list.open; onClicked: { r.session = line.index; list.open = false; pass.forceActiveFocus() } } } } } }
        }
        // ── живлення: червона кнопка знизу ──
        Power {
            id: power
            visible: r.here && acts.length > 0; anchors.horizontalCenter: parent.horizontalCenter; y: page.height - 88 + 60 * (1 - r.part(0.5)); opacity: r.part(0.5)
            face: small.name; paper: r.light ? "#f2ffffff" : "#e6000000"; ink: r.ink; hint: r.t[8]
            acts: [sddm.canSuspend && { id: "sleep", label: r.t[5], path: "M20.5 13.5 A8.5 8.5 0 1 1 10.5 3.5 A7 7 0 0 0 20.5 13.5 Z", tint: "#7fa8ff" },
                sddm.canReboot && { id: "again", label: r.t[4], path: "M20 11 A8 8 0 1 0 18.5 16.5 M20 5 V11 H14", tint: "#ffb04d" },
                sddm.canPowerOff && { id: "off", label: r.t[3], path: "M12 3 V12 M7 6.3 A8 8 0 1 0 17 6.3", tint: "#ff4555" }].filter(Boolean)
            onOpenChanged: if (open) list.open = false
            onAct: id => r.act(id)
            onClosed: pass.forceActiveFocus()
        }
        // ── світла чи темна ──
        Sky { visible: r.here; anchors.right: parent.right; anchors.rightMargin: 32; y: page.height - 80 + 40 * (1 - r.part(0.5)); opacity: r.part(0.5); day: r.want; accent: r.accent; onClicked: { r.flip(); pass.forceActiveFocus() } }
    }
    // вітання
    Text { anchors.centerIn: parent; text: r.t[2] + (r.who ? ", " + r.who.full.split(" ")[0] : ""); textFormat: Text.PlainText; color: r.ink; opacity: r.good ? 1 : 0; scale: r.good ? r.k : r.k * 0.9; Behavior on opacity { SequentialAnimation { PauseAnimation { duration: 160 } NumberAnimation { duration: 420 } } } Behavior on scale { NumberAnimation { duration: 800; easing.type: Easing.OutCubic } } font { family: big.name; pixelSize: 44; weight: 700 } }

    }

    // старий вигляд поверх нового: хвиля від кнопки його розганяє
    ShaderEffectSource { id: shot; anchors.fill: parent; sourceItem: scene; live: false; visible: false; onScheduledUpdateCompleted: r.turn() }
    ShaderEffect {
        id: cover
        anchors.fill: parent; visible: wait || ring > 0 && ring < far || sweep.running
        property bool wait: false
        property real far: Math.hypot(width, height) + 60
        property real ring: 1e9
        property variant shot: shot
        property vector2d from: Qt.vector2d(width - 84 * r.k, height - 56 * r.k)
        property vector2d res: Qt.vector2d(width, height)
        property color glow: r.light ? "#fff1c4" : r.own
        fragmentShader: "sweep.frag.qsb"
        NumberAnimation { id: sweep; target: cover; property: "ring"; easing.type: Easing.InOutQuad; onFinished: { r.light = r.want; cover.ring = cover.far } }
    }
    // прощання
    Rectangle { anchors.fill: parent; color: "#000000"; visible: opacity > 0; opacity: r.leaving ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } }
        Text { anchors.centerIn: parent; text: r.leaving === "again" ? r.t[10] : r.t[9]; color: "#ffffff"; opacity: 0.9; scale: r.k; font { family: big.name; pixelSize: 30; weight: 600 } } }
    // заставка Driftline
    Loader { id: veil; anchors.fill: parent; active: true; onStatusChanged: if (status === Loader.Error) r.show()
        readonly property bool soft: r.soft; onSoftChanged: if (soft) { active = false; r.show() }
        sourceComponent: Opening { accent: r.own; accent2: r.own2; face: big.name; k: r.k; onReveal: r.show(); onDone: veil.active = false
            MouseArea { anchors.fill: parent; enabled: !parent.leaving; onClicked: parent.skip() } } }

    function enter() { if (busy || !login) return; busy = true; bad = false; told = ""; list.open = false; sddm.login(login, pass.text, session) }
    // SDDM мовчить: не лишаємо людину перед вічним кружальцем
    Timer { interval: 25000; running: r.busy && !r.good; onTriggered: { r.busy = false; pass.forceActiveFocus() } }
    Connections {
        target: sddm
        function onLoginSucceeded() { r.good = true }
        function onLoginFailed() { r.busy = false; r.bad = true; pass.text = ""; shake.restart(); Qt.callLater(() => pass.forceActiveFocus()) }
        function onInformationMessage(message) { r.told = message }
    }
    Component.onCompleted: { recall(); if (here) { if (userModel.count === 0 && typeof userModel.count !== "undefined") asked.forceActiveFocus(); else pass.forceActiveFocus() } }
}
