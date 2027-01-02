import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.qml.core

Scope {
    id: root
    property var cfg
    property bool dnd: false
    property bool calls: !dnd       // дзвінки можна лишити й тоді, коли решта чекає
    property var opts
    signal received(var note)
    property real islandWidth: 260
    readonly property string pos: opts.notifPos
    // гра чи програма на весь екран: острова не видно
    property bool full: false
    readonly property bool docked: full || pos === "island"
    // звідки виповзає крапля: з острова, а на весь екран з-за верхнього краю, там, де був би острів
    readonly property real lipWidth: Math.min(island.width, 300)
    readonly property rect source: full ? Qt.rect(island.x + (island.width - lipWidth) / 2, -40, lipWidth, 40) : island

    property string layout: ""
    // картка, у якій зараз пишуть відповідь
    property var replying: null

    NotificationServer {
        id: server
        inlineReplySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            if (!n.transient) root.received({ app: n.appName || L.t("Інше"), icon: n.appIcon || n.desktopEntry || "", text: n.summary, desk: n.desktopEntry || "", body: n.body.replace(/<[^>]*>/g, "").replace(/\s+/g, " ").slice(0, 200), at: Date.now() })
            if (root.calls) Calls.heard(n)
            n.tracked = !root.dnd
            if (n.tracked && root.opts.notifSound) Quickshell.execDetached(["pw-play", Quickshell.shellPath("assets/tones/" + (root.opts.notifTone || "notify") + ".wav")])
        }
    }

    // дзвінок показує сам острів, картки для нього не треба
    ScriptModel { id: cards; values: server.trackedNotifications.values.filter(n => n !== Calls.note) }

    component Round: Rectangle {
        id: round
        property string label
        signal clicked()
        width: 44; height: 44; radius: 22
        color: rm.containsMouse ? Theme.alt("#48484a", Theme.fade(0.2)) : Theme.alt("#2c2c2e", Theme.fade(0.1))
        scale: rm.pressed ? 0.85 : rm.containsMouse ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
        Text { anchors.centerIn: parent; text: round.label; color: Theme.alt("#ffffff", Theme.text); font.pixelSize: 20 }
        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onClicked: round.clicked() }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool on: false
        signal clicked()
        height: 36; radius: 18
        color: on ? root.cfg.accent : pm.containsMouse ? Theme.alt("#48484a", Theme.fade(0.2)) : Theme.alt("#2c2c2e", Theme.fade(0.1))
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        scale: pm.pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
        Text { anchors.centerIn: parent; width: Math.min(implicitWidth, pill.width - 14); elide: Text.ElideRight; text: pill.label; color: pill.on ? "#000000" : Theme.alt("#ffffff", Theme.text); font { pixelSize: 13; bold: pill.on } }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    // де зараз острів (екранні координати) і якого він кольору
    property rect island: Qt.rect(830, 6, 260, 40)
    property real islandRadius: 20
    property color skin: "#000000"
    // перша картка на острові: її форму малює "вода"
    property rect drop
    property real stick: 0
    readonly property real gap: 22
    // друга картка: її прямокутник, низ верхньої, відстань між ними й "липкість" під час злиття
    property rect tail
    property real headBottom: 0
    property real fuse: 0
    readonly property real sep: 8
    property bool solo: false           // острів розкритий: під ним лише одне сповіщення
    // чекає третє: найстаріша зливається раніше і звільняє місце
    Timer {
        interval: 3000; repeat: true; running: cards.values.length > 2
        onTriggered: {
            for (let i = 0; i < 2; i++) {
                const c = rep.itemAt(i)
                if (c && !c.pinned) { c.close(true); break }
            }
        }
    }
    signal absorbed()
    // крапля виходить з острова або ще не повернулась: поверх повноекранного вікна острів має бути видно
    readonly property bool needsIsland: docked && win.visible
    property rect lost
    property real gone: 0
    NumberAnimation { id: eat; target: root; property: "gone"; from: 0; to: 1; duration: 520; easing.type: Easing.InCubic; onFinished: root.absorbed() }
    function mix(a, b) { return a + (b - a) * gone }

    PanelWindow {
        id: win
        screen: Screens.seat
        visible: cards.values.length > 0 || eat.running
        anchors { top: true; left: true; right: true }
        implicitHeight: 720
        exclusiveZone: Screens.over
        color: "transparent"
        mask: Region { item: column }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.replying ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Goo {
            visible: root.docked
            island: root.source; islandRadius: root.full ? 20 : root.islandRadius
            drop: eat.running ? Qt.rect(root.mix(root.lost.x, root.source.x + root.source.width / 2 - 30), root.mix(root.lost.y, root.source.y + root.source.height - 30), root.mix(root.lost.width, 60), root.mix(root.lost.height, 28)) : root.drop
            stick: eat.running ? 56 * (1 - root.gone) : root.stick; color: root.skin
        }

        // нижня картка: теж "вода", щоб вона могла влитися у верхню
        Goo {
            visible: win.pair
            island: root.drop; islandRadius: 38
            drop: root.tail; stick: root.fuse; color: root.skin
        }

        readonly property bool pair: root.docked && !root.solo && rep.count > 1
        Connections { target: root; function onSoloChanged() { Qt.callLater(rep.arrange) } }

        Item {
            id: column
            width: 500; height: childrenRect.height
            x: root.docked ? Math.max(12, Math.min(win.width - width - 12, root.source.x + root.source.width / 2 - width / 2))
               : root.pos === "left" ? 12 : win.width - width - 12
            y: root.docked ? root.source.y + root.source.height + root.gap : 58

            Repeater {
                id: rep
                model: cards
                // розкладаємо на наступному такті, коли count та index уже зійшлись,
                // і завжди спершу верхню: нижня їде слідом за її краєм
                function arrange() {
                    const n = Math.min(count, 2)
                    for (let slot = 0; slot < n; slot++) {
                        const c = itemAt(root.docked ? n - 1 - slot : slot)
                        if (!c) continue
                        // з розкритим островом лишається тільки верхня; схована потім знову вийде з острова
                        if (root.solo && slot > 0) { c.slot = -1; c.appeared = false }
                        else c.place(slot)
                    }
                    // злиття, яке обірвалось разом із карткою, лишало б «липкість»: нижні злипались
                    let merging = false
                    for (let i = 0; i < count; i++) merging = merging || !!itemAt(i)?.merging
                    if (!merging) root.fuse = 0
                }
                onItemAdded: Qt.callLater(arrange)
                onItemRemoved: Qt.callLater(arrange)
                Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool typing: root.replying === modelData
                    // видно не більше двох (з розкритим островом одне), решта чекає своєї черги
                    readonly property bool shown: index < 2 && slot >= 0
                    // 0 верхня, 1 нижня; на острові найновіша зверху
                    property int slot: -1
                    property bool appeared: false
                    function place(s) {
                        if (!appeared) {
                            appeared = true; eat.stop()
                            // p скидаємо до того, як картка стане верхньою, щоб нижня не стрибнула
                            if (root.docked && s === 0) { p = 0; out.start() }
                        }
                        slot = s
                    }
                    readonly property bool first: root.docked && shown && slot === 0
                    readonly property bool pinned: typing || offer || party || ask
                    readonly property bool ask: modelData.hints[Updates.mark] === "nyask"
                    readonly property bool party: modelData.hints[Updates.mark] === "feast"
                    visible: shown
                    // нова версія Driftline: замість галочки кнопка, яку треба затиснути
                    readonly property bool offer: modelData.hints[Updates.mark] === "update" && Updates.can && (Updates.fresh || Updates.busy)

                    // p: вихід краплі з острова, exit: повернення назад
                    property real p: 1
                    property real exit: 0
                    property bool timedOut: false
                    function soft(v) { const x = Math.max(0, Math.min(1, v)); return x * x * (3 - 2 * x) }
                    // спершу крапля стискається, а трохи згодом піднімається
                    readonly property real squeeze: soft(exit / 0.7)
                    readonly property real rise: p * (1 - soft((exit - 0.25) / 0.75))
                    NumberAnimation { id: out; target: card; property: "p"; from: 0; to: 1; duration: 950; easing.type: Easing.InOutSine }
                    NumberAnimation { id: back; target: card; property: "exit"; to: 1; duration: 780; onFinished: { if (card.first) root.absorbed(); card.finish() } }
                    // m: злиття з іншою карткою
                    property real m: 0
                    NumberAnimation { id: merge; target: card; property: "m"; from: 0; to: 1; duration: 620; easing.type: Easing.InOutCubic; onFinished: card.finish() }
                    Timer { id: retry; interval: 80; onTriggered: card.close(card.timedOut) }
                    readonly property bool leaving: back.running || merge.running
                    readonly property bool merging: merge.running

                    // low: наскільки картка опущена під верхню
                    property real low: 0
                    NumberAnimation { id: promote; target: card; property: "low"; to: 0; duration: 420; easing.type: Easing.OutCubic }
                    onSlotChanged: {
                        if (slot !== 1) { promote.start(); return }
                        promote.stop(); low = 1
                        // прийшло нове, поки ця ховалась в острів: тоді вона вливається в нову
                        if (root.docked && back.running) { back.stop(); exit = 0; merge.start() }
                    }

                    function close(timeout) {
                        if (leaving) return
                        timedOut = timeout
                        if (!root.docked) { finish(); return }
                        const other = !root.solo && rep.count > 1 ? rep.itemAt(index === 0 ? 1 : 0) : null
                        if (!other) back.start()
                        else if (other.leaving) retry.restart()
                        else merge.start()
                    }
                    function finish() { if (timedOut) modelData?.expire(); else modelData?.dismiss() }
                    function lerp(a, b) { return a + (b - a) * m }

                    readonly property real spread: {
                        const q = Math.max(0, Math.min(1, (p - 0.3) / 0.7)) - 1
                        return (1 + 2.4 * q * q * q + 1.4 * q * q) * (1 - squeeze)
                    }
                    property real full: typing ? 140 : party ? 178 : ask ? 134 : 84
                    Behavior on full { NumberAnimation { duration: 360 * Load.k; easing.type: Load.back } }
                    readonly property real baseW: 96 + (column.width - 96) * spread
                    readonly property real baseH: 32 + (full - 32) * spread
                    width: lerp(baseW, 150)
                    height: lerp(baseH, 40)
                    radius: Math.min(38, height / 2); clip: true
                    x: (column.width - width) / 2
                    // куди вливається: у нижній край верхньої або у верхній край нижньої
                    y: lerp(low * Math.max(0, root.headBottom + root.sep), slot === 1 ? root.headBottom - 46 : baseH + root.sep + 6)
                    readonly property real lift: first ? -(root.gap + 32) * (1 - rise) : 0
                    transform: Translate { y: card.lift }
                    color: root.docked ? "transparent" : root.skin
                    NumberAnimation on scale { running: !root.docked && card.shown; from: 0.6; to: 1; duration: 460; easing.type: Load.back }
                    NumberAnimation on opacity { running: !root.docked && card.shown; from: 0; to: 1; duration: 220 }
                    Component.onDestruction: {
                        if (root.replying === modelData) root.replying = null
                        // програма сама закрила сповіщення: крапля все одно повертається в острів
                        if (first && exit < 1 && cards.values.length === 0) { root.lost = root.drop; eat.restart() }
                    }

                    Binding { target: root; property: "drop"; when: card.first; restoreMode: Binding.RestoreNone; value: Qt.rect(column.x + card.x, column.y + card.y + card.lift, card.width, card.height) }
                    Binding { target: root; property: "stick"; when: card.first; restoreMode: Binding.RestoreNone; value: 56 * (1 - Math.max(0, Math.min(1, (card.rise - 0.88) / 0.12))) * card.soft(card.rise / 0.4) }
                    Binding { target: root; property: "headBottom"; when: card.shown && card.slot === 0; restoreMode: Binding.RestoreNone; value: card.lift + Math.min(card.baseH, card.full) }
                    Binding { target: root; property: "tail"; when: card.shown && card.slot === 1; restoreMode: Binding.RestoreNone; value: Qt.rect(column.x + card.x, column.y + card.y, card.width, card.height) }
                    Binding { target: root; property: "fuse"; when: merge.running; value: 56 * card.soft(card.m / 0.3) * (1 - card.soft((card.m - 0.75) / 0.25)) }

                    // мікрофон: запис, потім розпізнавання будь-якою мовою
                    readonly property string wav: Quickshell.env("XDG_RUNTIME_DIR") + "/driftline-voice.wav"
                    property string voice: ""
                    onTypingChanged: if (!typing && rec.running) { voice = ""; rec.signal(2) }
                    function mic() {
                        if (rec.running) { voice = "work"; rec.signal(2) }
                        else if (voice !== "work") { voice = "rec"; rec.running = true }
                    }
                    Process {
                        id: rec
                        command: ["pw-record", "--rate", "16000", "--channels", "1", "--format", "s16", card.wav]
                        onExited: { if (card.voice === "work") stt.running = true; else card.voice = "" }
                    }
                    Process {
                        id: stt
                        command: ["sh", "-c", "PATH=\"$PATH:$HOME/.local/bin\"; whisper-cli -m \"$HOME/.local/share/whisper/model.bin\" -f \"$1\" -l \"$2\" -nt -np; rm -f \"$1\"", "stt", card.wav, Tongue.of(root.opts)]
                        stdout: StdioCollector { onStreamFinished: {
                            const t = text.replace(/\[[^\]]*\]/g, "").trim()
                            if (t) field.text = (field.text ? field.text + " " : "") + t
                            else Quickshell.execDetached(["notify-send", "Driftline", L.t("Голос не розпізнано. Перевір модель і мікрофон.")])
                            card.voice = ""; field.forceActiveFocus()
                        } }
                    }

                    function send() {
                        if (!field.text.trim()) return
                        root.replying = null
                        modelData.sendInlineReply(field.text)
                    }

                    Item {
                    id: body
                    x: (card.width - width) / 2; width: column.width; height: parent.height
                    opacity: Math.max(0, Math.min(1, (card.p - 0.7) / 0.3)) * (1 - card.soft(card.exit / 0.22)) * (1 - card.soft(card.m / 0.35))
                    // клац по картці відкриває програму, а якщо вона вміє, то й сам чат
                    MouseArea {
                        id: into
                        width: parent.width; height: 84; hoverEnabled: true; enabled: !card.offer && !card.party && !card.ask && !card.typing && !card.leaving
                        readonly property var note: ({ desk: card.modelData.desktopEntry, app: card.modelData.appName })
                        readonly property var act: card.modelData.actions.find(a => a.identifier === "default") ?? null
                        readonly property bool can: !!act || Apps.known(note)
                        cursorShape: can ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (can) { const a = act; Sfx.pick(); Apps.show(note, !!a); card.close(false); a?.invoke() }
                    }
                    ClippingRectangle {
                        x: 16; y: 16; width: 52; height: 52; radius: 26; color: root.cfg.accent
                        Text { anchors.centerIn: parent; text: card.modelData.summary.charAt(0).toUpperCase(); color: "#000000"; font { pixelSize: 22; bold: true } }
                        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: card.modelData.image }
                    }
                    Text { x: 82; y: 16; width: card.ask ? 330 : card.offer ? 190 : 200; text: card.modelData.summary; textFormat: Text.PlainText; elide: Text.ElideRight; color: Theme.alt("#ffffff", Theme.text); font { pixelSize: 16; bold: true } }
                    Text { visible: !card.offer && !card.ask; x: 290; y: 17; width: 90; text: card.modelData.appName; textFormat: Text.PlainText; elide: Text.ElideRight; color: Theme.alt("#64a8ff", Theme.fade(0.6)); font.pixelSize: 13 }
                    Text { x: 82; y: 42; width: card.ask ? 330 : card.offer ? 190 : 298; text: card.party ? Party.about : !card.offer ? card.modelData.body : Updates.phase === "fetch" ? L.t("Завантажую оновлення") : Updates.phase === "pkgs" ? L.t("Доставляю програми") : Updates.phase === "restart" ? L.t("Перезапускаю панель") : Updates.why || card.modelData.body; textFormat: Text.PlainText; elide: Text.ElideRight; maximumLineCount: 1; color: Theme.alt("#d0d0d5", Theme.fade(0.75)); font.pixelSize: 14 }
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 16; y: 20; spacing: 10
                        HoldBtn { id: hold; visible: card.offer; cfg: root.opts; width: 146; height: 44; icon: Updates.busy ? "restart" : "down"; ink: Theme.alt("#ffffff", Theme.text); label: Updates.busy ? L.t("Оновлюю") : L.t("Оновити"); busy: Updates.busy; progress: Updates.progress; onHeld: Updates.run() }
                        Round { label: card.offer ? "✕" : "✓"; onClicked: card.close(false) }
                        Round { label: "↩"; visible: card.modelData.hasInlineReply; onClicked: { root.replying = card.modelData; field.forceActiveFocus() } }
                    }

                    // святковий стіл: скільки стояти, музика далі, прибрати зараз
                    HoverHandler { id: over; enabled: card.party || card.ask }
                    Connections { target: Party; enabled: card.ask; function onAsksChanged() { card.close(true) } }
                    Connections { target: root.opts; enabled: card.ask; function onNyPlanChanged() { if (root.opts.nyPlan) card.close(true) } }
                    Connections { target: Party; enabled: card.party; function onOnChanged() { if (!Party.on) card.close(true) } }
                    Row {
                        x: 16; y: 82; spacing: 6; visible: card.ask
                        Repeater {
                            model: card.ask ? Party.answers : []
                            Pill { required property var modelData; required property int index; width: 152; label: L.t(modelData[0]); on: index === 0; onClicked: { card.close(false); Party.save("nyPlan", modelData[1]) } }
                        }
                    }
                    Column {
                        x: 16; y: 82; width: parent.width - 32; spacing: 8; visible: card.party
                        Row {
                            spacing: 6
                            Repeater {
                                model: card.party ? Party.terms : []
                                Pill { required property var modelData; width: 112.5; label: L.t(modelData[0]); on: root.opts.nyStay === modelData[1]; onClicked: { Sfx.pick(); Party.save("nyStay", modelData[1]); life.restart() } }
                            }
                        }
                        Row {
                            spacing: 6
                            Pill { width: 231; label: Party.keep ? L.t("Вимкнути музику") : L.t("Грати музику далі"); on: Party.keep; onClicked: { if (Party.keep) Party.off(); else Party.music(true); life.restart() } }
                            Pill { width: 231; label: L.t("Прибрати зараз"); onClicked: { card.close(false); Party.stop() } }
                        }
                    }

                    // мова зліва: підстрибує при кожній зміні
                    Rectangle {
                        id: lang
                        x: 16; y: 84; width: langText.width + 24; height: 40; radius: 20; color: Theme.alt("#1c1c1e", Theme.fade(0.07))
                        visible: card.typing
                        Text { id: langText; anchors.centerIn: parent; text: root.layout; color: root.cfg.accent; font.bold: true }
                        NumberAnimation { id: hop; target: lang; property: "scale"; from: 1.3; to: 1; duration: 380; easing.type: Load.back }
                        Connections { target: root; function onLayoutChanged() { hop.restart() } }
                    }
                    Rectangle {
                        x: lang.x + lang.width + 8; y: 84; width: body.width - x - 124; height: 40; radius: 20; color: Theme.alt("#1c1c1e", Theme.fade(0.07))
                        visible: card.typing
                        TextInput {
                            font.family: Theme.face
                            KeySound {}
                            id: field
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                            verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.alt("#ffffff", Theme.text); font.pixelSize: 14
                            onAccepted: card.send()
                            Keys.onEscapePressed: root.replying = null
                        }
                    }
                    Round {
                        id: micBtn
                        anchors.right: parent.right; anchors.rightMargin: 70; y: 82; visible: card.typing
                        label: card.voice === "work" ? "…" : "🎙"
                        onClicked: card.mic()
                        Rectangle {
                            anchors.fill: parent; radius: 22; z: -1; color: "#ff453a"; visible: card.voice === "rec"
                            NumberAnimation on scale { running: card.voice === "rec"; loops: Animation.Infinite; from: 1; to: 1.6; duration: 900 }
                            NumberAnimation on opacity { running: card.voice === "rec"; loops: Animation.Infinite; from: 0.8; to: 0; duration: 900 }
                        }
                    }
                    Text { visible: card.typing && card.voice !== ""; x: 82; y: 64; text: card.voice === "rec" ? L.t("Говори… тисни 🎙, щоб закінчити") : L.t("Розпізнаю…"); color: "#ff6b61"; font.pixelSize: 12 }
                    Round { anchors.right: parent.right; anchors.rightMargin: 16; y: 82; label: "➤"; visible: card.typing; onClicked: card.send() }

                    }
                    // поки пишеш, сповіщення не зникає
                    Timer { id: life; interval: (card.ask ? 180 : card.party ? 40 : card.offer ? Math.max(20, root.opts.notifSec) : root.opts.notifSec) * 1000; running: card.shown && !card.typing && !((card.party || card.ask) && over.hovered) && !(card.offer && (hold.holding || Updates.busy)); onTriggered: card.close(true) }
                    Connections { target: card.modelData; function onBodyChanged() { back.stop(); merge.stop(); retry.stop(); card.exit = 0; card.m = 0; life.restart() } }
                }
            }
        }
    }
}
