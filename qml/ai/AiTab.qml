import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// вкладка «ШІ»: розмови зліва, чат справа; без ключа спершу підключення
Item {
    id: n
    property var cfg
    property var s
    property int corner: 0      // місце вгорі праворуч під хрестик бічного вікна
    property var host: null     // бічне вікно не має свого голосу: говорить і слухає вкладка в меню
    width: 880; height: 380
    property bool setup: false
    property var attached: []
    property var loadJobs: []
    property bool reading: false
    property bool sendAfterLoad: false
    property string uploadError: ""
    readonly property int traySpace: (attached.length > 0 || reading ? 46 : 0) + (uploadError !== "" ? 22 : 0)
    readonly property bool joining: setup || !Ai.ready
    readonly property bool choosing: (pick.visible || spot.visible) && !joining
    function shut() { pick.visible = false; spot.visible = false }
    readonly property bool typing: edit.activeFocus || keys.typing
    function land() { if (visible && !joining && !choosing) edit.forceActiveFocus() }
    onVisibleChanged: if (visible) { setup = false; shut(); Qt.callLater(land); foot.snap(); enter.restart() }
    // меню закрили: розмова триває, а що відбувається, показує острів
    onVoiceChanged: if (voice === "" && brain.running) warm.restart()
    Connections { target: Ai; enabled: !!n.host; function onLiveFailed() { n.uploadError = L.t("Живий голос зараз недоступний, слухаю по-старому") } }
    // що зараз із голосом: живий (Gemini Live) чи по кроках
    readonly property string mood: Ai.voiceLive ? (({ listen: "listen", speak: "speak", work: "work" })[Ai.vstate] ?? "wait") : host ? host.voice : voice
    onMoodChanged: if (!host && !visible) tell()
    Connections {
        target: Ai; enabled: !n.host
        function onLiveFailed() { n.uploadError = L.t("Живий голос зараз недоступний, слухаю по-старому"); if (Ai.handed) { const t = Ai.handed; Ai.handed = null; onRequested(t) } else n.listen() }
        // покликали на ім'я й одразу попросили, а живої розмови немає
        function onRequested(t) { ear.running = false; n.voice = "work"; n.heard(t) }
    }
    property bool told: false
    function tell() {
        // жива розмова міняє стан щосекунди: острів каже лише про початок і кінець, а не скаче
        if (Ai.voiceLive) { if (!told) { told = true; Ai.voiceState(L.t("Жива розмова") + " · " + (Ai.who[Ai.by]?.name ?? "")) } return }
        told = false
        const t = ({ listen: L.t("Слухаю…"), work: Ai.voiceLive ? L.t("Працюю…") : L.t("Розпізнаю…"), wait: L.t("Думаю…"), speak: L.t("Відповідаю…") })[mood]
        Ai.voiceState(t ?? L.t("Розмову завершено"))
    }
    Connections { target: n.s; function onOpenChanged() { if (n.s.open) Qt.callLater(n.land) } }
    onJoiningChanged: Qt.callLater(land)

    function prepare(request) {
        uploadError = ""
        loadJobs = loadJobs.concat([request])
        readNext()
    }
    function readNext() {
        if (reading || !loadJobs.length || prepareFile.running) return
        reading = true
        prepareFile.query = JSON.stringify(loadJobs[0]); prepareFile.running = true
    }
    function loaded(text) {
        reading = false
        loadJobs = loadJobs.slice(1)
        let d = {}
        try { d = JSON.parse(text) } catch (e) { d = { error: L.t("Не вдалося підготувати файл") } }
        if (d.error) uploadError = ({
            missing: L.t("Цього файла більше немає"),
            secret: L.t("Файли з ключами або паролями не можна додавати до чату"),
            too_large: L.t("Файл більший за 25 МБ"),
            unsupported: L.t("Цей тип файла поки не підтримується"),
            bad_path: L.t("Цю адресу файла не можна додати"),
            clipboard_empty: L.t("Буфер обміну порожній"),
            too_many: L.t("За раз можна додати не більше 10 файлів"),
            nopdf: L.t("Щоб читати PDF, встанови пакет poppler"),
            pdfempty: L.t("У цьому PDF немає тексту, лише картинки"),
            read_failed: L.t("Не вдалося прочитати буфер або файл")
        })[d.error] ?? d.error
        if (Array.isArray(d.files)) { const all = attached.concat(d.files); if (all.length > 10) uploadError = L.t("За раз можна додати не більше 10 файлів"); attached = all.slice(0, 10) }
        if (typeof d.text === "string" && d.text) { if (edit.selectionStart !== edit.selectionEnd) edit.remove(edit.selectionStart, edit.selectionEnd); edit.insert(edit.cursorPosition, d.text) }
        if (uploadError) { sendAfterLoad = false; refused.restart() }      // файл не підійшов: без нього не надсилаємо
    }
    Timer { id: refused; interval: 1200 }      // Enter, натиснутий ще до того, як людина побачила відмову, не рахуємо
    function paste() { prepare({ mode: "paste" }) }

    // ── розмова голосом: слухає до паузи, відправляє, читає відповідь уголос і слухає знову ──
    readonly property string wav: Quickshell.env("XDG_RUNTIME_DIR") + "/driftline-ask.wav"
    property string voice: ""       // "listen" слухає, "work" розпізнає, "wait" чекає відповідь, "speak" говорить
    property bool loud: false       // є чим говорити; без цього це просто диктування
    Process { id: can; running: !n.host; command: ["python3", Quickshell.shellPath("scripts/say.py"), "--check", Ai.by]; onExited: code => n.loud = code === 0 }
    function mic(called) {
        if (host) { host.mic(called); return }
        if (Ai.voiceLive) Ai.hangup("")
        else if (voice !== "") hush()
        else { uploadError = ""; if (!Ai.talkStart(Tongue.of(n.cfg), called === true)) listen() }
    }
    function listen() { voice = "listen"; ear.over = false; ear.running = true; if (!can.running) can.running = true; warm.stop(); brain.running = Ai.by !== "gemini" }
    // під час розмови модель лишається в пам'яті: розпізнає вдвічі швидше
    Process { id: brain; command: ["setpriv", "--pdeathsig", "TERM", "sh", "-c", "PATH=\"$PATH:$HOME/.local/bin\"; exec whisper-server -m \"$HOME/.local/share/whisper/model.bin\" --host 127.0.0.1 --port 8177 -nt"] }
    Timer { id: warm; interval: 60000; onTriggered: brain.running = false }
    function hush() {
        voice = ""; Ai.spoken = ""
        ear.running = false; stt.running = false; mouth.running = false
    }
    function heard(t) {
        t = t.replace(/\[[^\]]*\]|\([^)]*\)/g, "").trim()
        if (!t) { hush(); Quickshell.execDetached(["notify-send", "Driftline", L.t("Голос не розпізнано. Перевір модель і мікрофон.")]); return }
        edit.text = (edit.text.trim() ? edit.text.trim() + " " : "") + t
        Ai.spoken = loud ? n.cfg.lang || "en" : ""; voice = loud ? "wait" : ""
        if (!go()) hush()
    }
    function answer() {
        if (voice !== "wait" || Ai.busy || Ai.pending.length) return
        const m = Ai.chat?.msgs[Ai.chat.msgs.length - 1]
        if (m?.role !== "assistant" || !m.content || m.bad) { hush(); return }
        voice = "speak"; mouth.words = m.content; mouth.stdinEnabled = true; mouth.running = true
        ear.over = true; ear.running = true      // чекаємо, чи не перебиють
    }
    Connections { target: Ai; enabled: !n.host; function onAnswered() { Qt.callLater(n.answer) } }
    Process {
        id: ear
        property bool over: false
        command: ["python3", Quickshell.shellPath("scripts/listen.py"), n.wav].concat(over ? ["--over"] : [])
        // перебили: замовкаємо й дослуховуємо
        stdout: SplitParser { onRead: l => { if (l === "cut" && n.voice === "speak") { n.voice = "listen"; mouth.running = false } } }
        onExited: code => { if (n.voice !== "listen") return; if (code === 0) { n.voice = "work"; n.recognise() } else n.hush() }
    }
    // з Gemini слухає сам Gemini (знає, про що розмова), інакше whisper на цьому ПК
    function recognise() {
        const talk = (Ai.chat?.msgs ?? []).slice(-6).filter(m => m.content).map(m => [m.role, m.content.slice(0, 300)])
        stt.query = JSON.stringify({ wav: wav, lang: Tongue.of(cfg), talk: talk })
        stt.hint = talk.length ? talk[talk.length - 1][1].slice(0, 200) : ""
        stt.stdinEnabled = true; stt.running = true
    }
    Process {
        id: stt
        property string query
        property string hint
        command: ["sh", "-c", "PATH=\"$PATH:$HOME/.local/bin\"; read -r q; if [ \"$3\" = gemini ] && t=$(printf '%s\\n' \"$q\" | python3 \"$5\"); then printf '%s\\n' \"$t\"; else curl -sf -m 30 -F file=@\"$1\" -F language=\"$2\" -F prompt=\"$4\" -F response_format=text http://127.0.0.1:8177/inference || whisper-cli -m \"$HOME/.local/share/whisper/model.bin\" -f \"$1\" -l \"$2\" --prompt \"$4\" -nt -np; fi; rm -f -- \"$1\"", "stt", n.wav,
            Tongue.of(n.cfg), Ai.by, hint, Quickshell.shellPath("scripts/hear.py")]
        stdinEnabled: true
        onStarted: { write(query + "\n"); stdinEnabled = false }
        stdout: StdioCollector { onStreamFinished: if (n.voice === "work") n.heard(text) }
    }
    Process {
        id: mouth
        property string words
        command: ["python3", Quickshell.shellPath("scripts/say.py"), Ai.by]; stdinEnabled: true
        onStarted: { write(JSON.stringify(words) + "\n"); stdinEnabled = false }
        onExited: if (n.voice === "speak") { n.voice = "listen"; if (ear.running) ear.signal(10); else n.listen() }
    }
    function addFiles(urls) {
        const list = Array.from(urls).map(String)
        if (list.length) prepare({ mode: "files", files: list })
    }
    Process {
        id: prepareFile
        property string query
        command: ["python3", Quickshell.shellPath("scripts/aiattach.py")]
        stdinEnabled: true
        onStarted: { write(query + "\n"); query = "" }
        stdout: StdioCollector { onStreamFinished: n.loaded(text) }
        // наступний файл беремо, лише коли попередня програма справді вийшла
        onRunningChanged: if (!running) Qt.callLater(() => { if (n.loadJobs.length) n.readNext(); else if (n.sendAfterLoad && !n.reading) n.go() })
    }

    // ── розмови ──
    // клац повз кнопки не має закривати меню посеред розмови
    MouseArea { anchors.fill: parent; onClicked: if (!n.joining && !n.choosing) edit.forceActiveFocus() }
    ParallelAnimation {
        id: enter
        SequentialAnimation { PropertyAction { target: side; property: "opacity"; value: 0 } ParallelAnimation {
            NumberAnimation { target: side; property: "opacity"; to: 1; duration: 240 }
            NumberAnimation { target: sideAt; property: "x"; from: -22; to: 0; duration: 340; easing.type: Easing.OutCubic } } }
        SequentialAnimation { PropertyAction { target: pane; property: "born"; value: 0 } PauseAnimation { duration: 60 } ParallelAnimation {
            NumberAnimation { target: pane; property: "born"; to: 1; duration: 240 }
            NumberAnimation { target: paneAt; property: "y"; from: 16; to: 0; duration: 340; easing.type: Easing.OutCubic } } }
    }
    Rectangle {
        id: side
        transform: Translate { id: sideAt }
        width: 230; height: n.height; radius: 24; color: Theme.fade(0.055)
        Btn { x: 12; y: 12; width: 206; cfg: n.cfg; on: true; label: L.t("+  Нова розмова"); onClicked: { n.setup = false; n.shut(); Ai.fresh(); n.land() } }
        T { visible: Ai.chats.length === 0; x: 14; width: 202; y: 66; text: L.t("Тут будуть твої розмови"); opacity: 0.45; wrapMode: Text.Wrap }
        ListView {
            id: list
            signal closed(int at)
            x: 12; y: 56; width: 206; height: n.height - 116; clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
            model: Ai.chats.length
            Rectangle {
                parent: list.contentItem; z: -1; width: 206; height: 38; radius: 14; color: Qt.alpha(n.cfg.color1, 0.28)
                readonly property int at: Ai.chats.findIndex(c => c.id === Ai.cur)
                visible: at >= 0; y: at * 42
                Behavior on y { enabled: n.visible; NumberAnimation { duration: 240 * Load.k; easing.type: Easing.OutCubic } }
            }
            delegate: Rectangle {
                id: row
                required property int index
                readonly property var it: Ai.chats[index]
                readonly property bool sel: it?.id === Ai.cur
                width: 206; height: 38; radius: 14
                transform: Translate { id: slide }
                SequentialAnimation {
                    id: leave
                    ParallelAnimation {
                        NumberAnimation { target: slide; property: "x"; to: -46; duration: 180; easing.type: Easing.InCubic }
                        NumberAnimation { target: row; property: "opacity"; to: 0; duration: 180 } }
                    ScriptAction { script: { const at = row.index, id = row.it.id, box = list; slide.x = 0; row.opacity = 1; Ai.drop(id); box.closed(at) } }
                }
                Connections { target: list; function onClosed(at) { if (row.index >= at) up.restart() } }
                NumberAnimation { id: up; target: slide; property: "y"; from: 42; to: 0; duration: 260; easing.type: Easing.OutCubic }
                color: !sel && (m.containsMouse || dm.containsMouse) ? Theme.fade(0.1) : "transparent"
                Component.onCompleted: if (n.visible) born.start()
                NumberAnimation { id: born; target: row; property: "opacity"; from: 0; to: 1; duration: 240 }
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                T { x: m.containsMouse && !row.sel ? 18 : 14; Behavior on x { NumberAnimation { duration: 160 * Load.k; easing.type: Easing.OutCubic } } width: 206 - 28 - (bin.visible ? 22 : 0); anchors.verticalCenter: parent.verticalCenter; text: row.it?.title || L.t("Нова розмова"); opacity: row.it?.title ? 1 : 0.5; font.bold: row.sel }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); n.setup = false; n.shut(); Ai.cur = row.it.id; n.land() } }
                Icon { id: bin; visible: m.containsMouse || dm.containsMouse; anchors.right: parent.right; anchors.rightMargin: 11; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "trash"; opacity: dm.containsMouse ? 1 : 0.5
                    MouseArea { id: dm; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; onClicked: { Sfx.pick(); if (!leave.running) leave.start() } } }
            }
        }
        // хто відповідає; клац відкриває вибір
        Rectangle {
            x: 12; y: n.height - 52; width: 206; height: 40; radius: 20; color: n.setup ? Qt.alpha(n.cfg.color1, 0.28) : wm.containsMouse ? Theme.fade(0.14) : Theme.fade(0.07)
            Behavior on color { ColorAnimation { duration: 160 * Load.k } }
            scale: wm.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } }
            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: "spark"; tint: n.cfg.color1
                rotation: n.setup ? 180 : 0; Behavior on rotation { NumberAnimation { duration: 420 * Load.k; easing.type: Load.back } } }
            T { x: 40; width: 154; anchors.verticalCenter: parent.verticalCenter; text: Ai.ready ? Ai.model : L.t("Не підключено") }
            MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); if (Ai.ready) n.setup = !n.setup } }
        }
    }

    AiSetup { id: keys; x: 242; corner: n.corner; cfg: n.cfg
        visible: opacity > 0; enabled: n.joining; opacity: n.joining ? 1 : 0; scale: n.joining ? 1 : 0.96; transformOrigin: Item.BottomLeft
        Behavior on opacity { enabled: n.visible; NumberAnimation { duration: 220 * Load.k } }
        Behavior on scale { enabled: n.visible; NumberAnimation { duration: 320 * Load.k; easing.type: Easing.OutCubic } } canLeave: Ai.ready; onLeave: n.setup = false; onOpened: url => { n.s.open = false; n.s.save("_link", url) } }

    AiFolder { id: pick; x: 242; corner: n.corner; visible: false; opacity: n.joining ? 0 : 1; enabled: !n.joining; cfg: n.cfg; onLeave: { visible = false; n.land() } onPicked: d => { Ai.give(d); visible = false; n.land() } }

    AiSpace { id: spot; x: 242; corner: n.corner; visible: false; opacity: n.joining ? 0 : 1; enabled: !n.joining; cfg: n.cfg; onLeave: { visible = false; n.land() }
        onShowing: n.s.open = false }   // меню не має затуляти стіл, на який щойно перейшли

    // ── чат ──
    Rectangle {
        readonly property bool shown: !n.joining && !pick.visible && !spot.visible
        visible: fade > 0; enabled: shown
        property real fade: shown ? 1 : 0
        Behavior on fade { enabled: n.visible; NumberAnimation { duration: 220 * Load.k } }
        onShownChanged: if (shown && n.visible) enter.restart()
        scale: 0.97 + 0.03 * fade
        x: 242; width: 638; height: n.height; radius: 24; color: Theme.fade(0.055)
        readonly property var msgs: Ai.chat?.msgs ?? []
        id: pane
        transform: Translate { id: paneAt }
        property real born: 1
        opacity: fade * born
        readonly property bool here: Ai.busy && Ai.busyIn === Ai.cur
        readonly property int queued: msgs.filter(m => m.wait).length      // чекають, доки закінчиться відповідь
        DropArea {
            id: fileDrop
            anchors.fill: parent
            onEntered: drag => { if (!drag.hasUrls) drag.accepted = false }
            onDropped: drop => { n.addFiles(drop.urls); drop.accept(Qt.CopyAction) }
        }
        Rectangle {
            visible: fileDrop.containsDrag
            anchors { fill: parent; margins: 8 }
            z: 20; radius: 22; color: Qt.alpha(n.cfg.color1, 0.2)
            border { width: 2; color: Qt.alpha(n.cfg.color1, 0.9) }
            Column {
                anchors.centerIn: parent; spacing: 10
                Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 34; height: 34; name: "file"; tint: n.cfg.color1 }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Відпусти файли, щоб додати до повідомлення"); font { pixelSize: 16; bold: true } }
            }
        }
        Flickable {
            id: flick
            x: 18; y: n.corner ? 52 : 12; width: 602; height: parent.height - y - 12 - box.height - (free.visible ? 26 : 0); clip: true; boundsBehavior: Flickable.StopAtBounds
            contentHeight: talk.height + 12
            Item { id: foot; property bool stick: true; function snap() { stick = true; flick.contentY = Math.max(0, flick.contentHeight - flick.height) } }
            // нижній край тримаємо на виду, доки людина сама не прокрутила вгору
            onContentHeightChanged: if (foot.stick) contentY = Math.max(0, contentHeight - height)
            onHeightChanged: if (foot.stick) contentY = Math.max(0, contentHeight - height)
            onMovementEnded: foot.stick = contentY + height > contentHeight - 30
            WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => { flick.contentY = Math.max(0, Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY - e.angleDelta.y * 0.7)); foot.stick = flick.contentY + flick.height > flick.contentHeight - 30 } }
            Column {
                id: talk
                width: 602; spacing: 10
                transform: Translate { id: page }
                Connections { target: Ai; function onCurChanged() { if (n.visible) turn.restart() } }
                ParallelAnimation {
                    id: turn
                    NumberAnimation { target: talk; property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic }
                    NumberAnimation { target: page; property: "y"; from: 14; to: 0; duration: 320; easing.type: Easing.OutCubic }
                }
                Repeater { model: pane.msgs.length - pane.queued; AiSay { required property int index; cfg: n.cfg; msg: pane.msgs[index] ?? ({}); last: index === pane.msgs.length - 1 && !pane.here; onAgain: { foot.snap(); Ai.again() } onUndo: Ai.undo(index) } }
                AiSay { visible: pane.here && Ai.voiceLive && Ai.heard !== ""; cfg: n.cfg; msg: ({ role: "user", content: Ai.heard }); arrive: true }
                AiSay { arrive: true; visible: pane.here && (Ai.live !== "" || Ai.did.length > 0); cfg: n.cfg; msg: ({ role: "assistant", content: Ai.live, did: Ai.did }); live: true; edge: Ai.edge }
                AiAsk { visible: pane.here && !!Ai.asking; cfg: n.cfg; it: Ai.asking; onAnswer: (ok, always) => Ai.reply(ok, always) }
                // думає: хвиля з трьох крапель
                Row {
                    visible: pane.here && !Ai.asking && (Ai.live === "" || Ai.step !== "") && (!Ai.voiceLive || n.mood === "wait" || n.mood === "work"); spacing: 6; height: 30; x: 4
                    Repeater { model: 3; Rectangle {
                        id: dot
                        required property int index
                        y: 12; width: 8; height: 8; radius: 4; color: n.cfg.color1
                        SequentialAnimation on y { running: dot.visible; loops: Animation.Infinite
                            PauseAnimation { duration: dot.index * 130 } NumberAnimation { to: 5; duration: 260; easing.type: Easing.OutSine } NumberAnimation { to: 12; duration: 320; easing.type: Easing.InSine } PauseAnimation { duration: 520 - dot.index * 130 } }
                    } }
                    T { visible: Ai.step !== ""; y: 6; leftPadding: 6; width: Math.min(implicitWidth, 540); text: Ai.step; opacity: 0.6; elide: Text.ElideMiddle }
                }
                Repeater { model: pane.queued; AiSay { required property int index; cfg: n.cfg; msg: pane.msgs[pane.msgs.length - pane.queued + index] ?? ({}); opacity: 0.55 } }
            }
        }
        Column {
            id: blank
            visible: opacity > 0; opacity: pane.msgs.length === 0 && !pane.here ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 240 * Load.k } }
            anchors.horizontalCenter: parent.horizontalCenter; y: (flick.height - height) / 2 + (opacity < 1 ? 26 - 14 * opacity : 12); spacing: 10
            Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 38; height: 38; name: "spark"; tint: n.cfg.color1
                // іскра «дихає», доки розмова порожня
                SequentialAnimation on scale { running: blank.visible && n.visible; loops: Animation.Infinite
                    NumberAnimation { to: 1.14; duration: 1100; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine } } }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Питай що завгодно"); font { pixelSize: 18; bold: true } }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Він може глянути на екран, виконати команду чи змінити файл, але спершу спитає"); width: Math.min(implicitWidth, 560); elide: Text.ElideMiddle; opacity: 0.55 }
        }
        // що дозволено без запитань; клац скасовує
        Row {
            id: free
            visible: Ai.free.length > 0; x: 22; y: box.y - 24; spacing: 8
            T { width: Math.min(implicitWidth, 430); text: L.t("Без запитань: ") + Ai.free.join(", "); font.pixelSize: 12; opacity: 0.6 }
            T { text: L.t("Питати знову"); font { pixelSize: 12; bold: true } color: n.cfg.color1; opacity: Ai.busy ? 0.4 : 1
                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: { if (Ai.busy) return; Sfx.pick(); Ai.askAgain() } } }
        }
        Rectangle {
            id: box
            x: 12; width: parent.width - 24; height: Math.min(168, Math.max(44, edit.contentHeight + 24) + n.traySpace); y: parent.height - height - 12; radius: 22
            Behavior on height { enabled: n.visible; NumberAnimation { duration: 180 * Load.k; easing.type: Easing.OutCubic } }
            color: Theme.fade(edit.activeFocus ? 0.12 : 0.08); border { width: edit.activeFocus ? 2 : 0; color: n.cfg.color1 }
            Item {
                visible: n.traySpace > 0
                x: 10; y: 7; width: parent.width - 20; height: n.traySpace
                ListView {
                    width: parent.width; height: 40; orientation: ListView.Horizontal; spacing: 6; clip: true; boundsBehavior: Flickable.StopAtBounds
                    model: n.attached.length + (n.reading ? 1 : 0)
                    delegate: Rectangle {
                        required property int index
                        readonly property var file: index < n.attached.length ? n.attached[index] : null
                        width: file ? 148 : 166; height: 40; radius: 15
                        color: file ? Theme.fade(0.09) : Qt.alpha(n.cfg.color1, 0.14)
                        Image {
                            visible: file?.kind === "image"; x: 5; y: 4; width: 32; height: 32
                            source: visible ? "file://" + file.path : ""; fillMode: Image.PreserveAspectCrop
                            asynchronous: true; sourceSize { width: 128; height: 128 }
                        }
                        Icon {
                            visible: !file || file.kind !== "image"; x: 10; anchors.verticalCenter: parent.verticalCenter
                            width: 18; height: 18; name: file ? "file" : "down"; tint: n.cfg.color1
                        }
                        T {
                            x: file?.kind === "image" ? 44 : 36; width: file ? parent.width - 64 : parent.width - 46
                            anchors.verticalCenter: parent.verticalCenter; text: file?.name ?? L.t("Читаю файли…")
                            elide: Text.ElideMiddle; font.pixelSize: 12
                        }
                        Rectangle {
                            visible: !file; x: parent.width - 25; anchors.verticalCenter: parent.verticalCenter
                            width: 10; height: 10; radius: 5; color: "transparent"
                            border { width: 2; color: n.cfg.color1 }
                            RotationAnimation on rotation { from: 0; to: 360; duration: 700; loops: Animation.Infinite; running: !file }
                            Rectangle { width: 3; height: 3; radius: 1.5; x: 0.5; y: -1; color: n.cfg.color1 }
                        }
                        MouseArea {
                            visible: !!file; anchors { top: parent.top; right: parent.right; bottom: parent.bottom } width: 24
                            onClicked: n.attached = n.attached.filter((x, i) => i !== index)
                            T { anchors.centerIn: parent; text: "×"; opacity: 0.65 }
                        }
                    }
                }
                T {
                    visible: n.uploadError !== ""; x: 8; y: n.traySpace - 22; width: parent.width - 16
                    height: 18; text: n.uploadError; color: "#ff8c86"; elide: Text.ElideRight; font.pixelSize: 11
                }
            }
            Flickable {
                id: ef
                x: chip.width + seat.width + 20; y: 12 + n.traySpace; width: parent.width - chip.width - seat.width - 114; height: parent.height - 24 - n.traySpace; clip: true; contentHeight: edit.contentHeight; boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    font.family: Theme.face
                    KeySound {}
                    id: edit
                    width: ef.width; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                    color: Theme.text; font.pixelSize: 15; selectionColor: n.cfg.color1; selectedTextColor: Theme.bg
                    // Enter надсилає, Shift + Enter починає новий рядок
                    Keys.onPressed: e => {
                        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_V) { e.accepted = true; n.paste(); return }
                        if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) { e.accepted = true; n.go() }
                    }
                    onCursorRectangleChanged: { const r = cursorRectangle; if (r.y < ef.contentY) ef.contentY = r.y; else if (r.y + r.height > ef.contentY + ef.height) ef.contentY = r.y + r.height - ef.height }
                    T { visible: edit.text === ""; text: n.mood === "listen" ? (Ai.voiceLive ? L.t("Слухаю…") + " · " + (Ai.who[Ai.by]?.name ?? "") : L.t("Слухаю… зроби паузу, і я відповім")) : n.mood === "work" ? (Ai.voiceLive ? L.t("Працюю…") : L.t("Розпізнаю…")) : n.mood === "wait" ? L.t("Думаю…") : n.mood === "speak" ? L.t("Відповідаю… можна перебити") : L.t("Напиши щось…"); font.pixelSize: 15; opacity: 0.4 }
                }
            }
            Row {
                id: wave
                readonly property bool on: n.mood !== "" && edit.text === ""
                visible: opacity > 0; opacity: on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } }
                anchors { right: parent.right; rightMargin: 88; verticalCenter: parent.verticalCenter } spacing: 3; height: 28
                property real t: 0
                NumberAnimation on t { running: wave.visible && n.visible; loops: Animation.Infinite; from: 0; to: 6.2832; duration: 900 }
                Repeater { model: 22; Rectangle {
                    required property int index
                    // посередині вище; слухаючи, росте від твого голосу, говорячи — сама
                    property real power: n.mood === "speak" ? 0.75 : n.mood === "listen" ? (Ai.voiceLive ? Math.min(1, 0.15 + Ai.level * 1.8) : 0.35) : 0.14
                    Behavior on power { NumberAnimation { duration: 140 } }
                    readonly property real shape: 1 - Math.abs(index - 10.5) / 14
                    width: 3; radius: 1.5; color: n.cfg.color1; anchors.verticalCenter: parent.verticalCenter
                    height: 4 + 22 * Math.min(1, power) * shape * (0.55 + 0.45 * Math.abs(Math.sin(wave.t + index * 0.7)))
                } }
            }
            MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.IBeamCursor; onClicked: edit.forceActiveFocus() }
            // тека, яку бачить ШІ
            Rectangle {
                id: chip
                anchors { left: parent.left; leftMargin: 6; bottom: parent.bottom; bottomMargin: 6 }
                width: Ai.dir ? Math.min(170, Math.ceil(fm2.advanceWidth) + 64) : 32; height: 32; radius: 16; opacity: Ai.busy ? 0.6 : 1
                color: Ai.dir ? Qt.alpha(n.cfg.color1, 0.28) : fm.containsMouse ? Theme.fade(0.16) : Theme.fade(0.08); Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "folder"; tint: Ai.dir ? n.cfg.color1 : Theme.text }
                TextMetrics { id: fm2; text: Ai.dir.replace(/.*\//, ""); font.pixelSize: 13 }
                T { visible: Ai.dir !== ""; x: 30; width: chip.width - 60; anchors.verticalCenter: parent.verticalCenter; text: fm2.text }
                MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (Ai.busy) return; Sfx.pick(); edit.focus = false; spot.visible = false; pick.show(Ai.dir) } }
                T { visible: Ai.dir !== ""; anchors { right: parent.right; rightMargin: 11; verticalCenter: parent.verticalCenter } text: "✕"; font.pixelSize: 11; opacity: xm.containsMouse ? 1 : 0.55
                    MouseArea { id: xm; anchors.fill: parent; anchors.margins: -9; hoverEnabled: true; onClicked: { Sfx.pick(); Ai.give("") } } }
            }
            // окремий стіл, на якому ШІ працює сам
            Rectangle {
                id: seat
                visible: Wm.hypr
                anchors { left: chip.right; leftMargin: 4; bottom: parent.bottom; bottomMargin: 6 }
                width: !Wm.hypr ? 0 : Ai.space ? 66 : 32; height: 32; radius: 16
                color: Ai.space ? Qt.alpha(n.cfg.color1, 0.28) : sm.containsMouse ? Theme.fade(0.16) : Theme.fade(0.08); Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                Behavior on width { enabled: n.visible; NumberAnimation { duration: 180 * Load.k; easing.type: Easing.OutCubic } }
                Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "desk"; tint: Ai.space ? n.cfg.color1 : Theme.text }
                T { visible: Ai.space > 0; x: 30; anchors.verticalCenter: parent.verticalCenter; text: Ai.space }
                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); edit.focus = false; pick.visible = false; spot.visible = true } }
                T { visible: Ai.space > 0; anchors { right: parent.right; rightMargin: 11; verticalCenter: parent.verticalCenter } text: "✕"; font.pixelSize: 11; opacity: om.containsMouse ? 1 : 0.55
                    MouseArea { id: om; anchors.fill: parent; anchors.margins: -9; hoverEnabled: true; onClicked: { Sfx.pick(); Ai.freeSpace() } } }
            }
            // мікрофон
            Rectangle {
                anchors { right: parent.right; rightMargin: 44; bottom: parent.bottom; bottomMargin: 6 } width: 32; height: 32; radius: 16
                color: n.mood === "listen" ? "#ff453a" : n.mood !== "" ? n.cfg.color1 : mm.containsMouse ? Theme.fade(0.16) : Theme.fade(0.08); Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                scale: mm.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } }
                Rectangle {
                    anchors.fill: parent; radius: 16; z: -1; color: n.mood === "listen" ? "#ff453a" : n.cfg.color1; visible: n.mood === "listen" || n.mood === "speak"
                    NumberAnimation on scale { running: (n.mood === "listen" || n.mood === "speak") && n.visible; loops: Animation.Infinite; from: 1; to: 1.6; duration: 900 }
                    NumberAnimation on opacity { running: (n.mood === "listen" || n.mood === "speak") && n.visible; loops: Animation.Infinite; from: 0.8; to: 0; duration: 900 }
                }
                Icon { anchors.centerIn: parent; width: 17; height: 17; name: "mic"; tint: n.mood === "listen" ? "#ffffff" : n.mood !== "" ? Theme.bg : Theme.text }
                MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); n.mic() } }
            }
            Rectangle {
                readonly property bool hasDraft: edit.text.trim() !== "" || n.attached.length > 0 || n.reading
                readonly property bool can: Ai.busy || hasDraft
                anchors { right: parent.right; rightMargin: 6; bottom: parent.bottom; bottomMargin: 6 } width: 32; height: 32; radius: 16; color: can ? n.cfg.color1 : Theme.fade(0.1)
                scale: gm.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } } Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                Icon { visible: !Ai.busy || parent.hasDraft; anchors.centerIn: parent; width: 17; height: 17; name: "send"; tint: parent.can ? Theme.bg : Theme.text }
                Rectangle { visible: Ai.busy && !parent.hasDraft; anchors.centerIn: parent; width: 11; height: 11; radius: 3; color: Theme.bg }
                MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); if (Ai.voiceLive && n.mood === "speak" && !parent.hasDraft) Ai.shush(); else if (Ai.busy && !parent.hasDraft) Ai.stop(); else n.go() } }
            }
        }
    }
    function go() {
        if (reading || loadJobs.length || prepareFile.running) { sendAfterLoad = true; return false }
        if (refused.running) return false
        if (!Ai.send(edit.text, attached)) return false
        edit.text = ""; attached = []; uploadError = ""; sendAfterLoad = false; foot.snap(); return true
    }
}
