import QtQuick
import Quickshell
import Qt.labs.folderlistmodel
import qs.qml.core

// обирач шпалер на весь екран: шпалера у фокусі одразу стає тлом, а знизу їде стрічка карток.
// Стрічка нескінченна: 15 карток переставляються навколо pos, тому кількість картинок не важить
Item {
    id: deck
    property var cfg
    property string folder
    property bool settled: true         // шпалера на столі вже та, яку поставили
    signal changed(string key, var value)
    signal applied(string path)
    signal closed()
    signal gone()

    // ---- стрічка
    property real away: web.on ? 1 : 0      // стрічка ховається, поки шукаємо
    Behavior on away { NumberAnimation { duration: 240 * Load.k } }
    property string tabNow: "all"       // all, loved (улюблені), net (з інтернету)
    readonly property bool loved: tabNow === "loved"
    readonly property bool finding: web.on    // відкрито пошук в інтернеті
    property var all: []
    // web_ кладе наш пошук, ddg_ лишила схожа програма
    readonly property var net: all.filter(p => /\/(web|ddg)_[^\/]*$/.test(p))
    readonly property var list: loved ? Favs.list : tabNow === "net" ? net : all
    readonly property int count: list.length
    // карток стільки, щоб стрічка діставала до країв і на широкому моніторі
    readonly property int half: Math.max(7, Math.ceil((width / 2 - 240) / (thin + gap)) + 1)
    readonly property int slots: half * 2 + 1
    readonly property bool loop: count >= slots
    property int target: 0
    property real pos: 0
    property bool glide: false
    property real lean: 0               // нахил від швидкості
    // випадковий стрибок: картки за швом беруться з іншого місця теки, тож крутитись недалеко
    property int seam: 1000000
    property int offA: 0
    property int offB: 0
    Behavior on pos { enabled: deck.glide; SpringAnimation { spring: 3.4; damping: 0.36; epsilon: 0.002 } }
    function real(v) { const r = v + (v > seam ? offB : offA); return loop ? ((r % count) + count) % count : r }
    function pathAt(v) { const r = real(v); return count > 0 && r >= 0 && r < count ? list[r] ?? "" : "" }
    readonly property string focus1: pathAt(target)
    readonly property string title: { const n = focus1.slice(focus1.lastIndexOf("/") + 1); return n.replace(/\.[^.]*$/, "").replace(/^(web|ddg)_/, "") }

    function aim(v) {
        if (!count || leaving) return
        v = loop ? Math.max(Math.round(pos) - 16, Math.min(Math.round(pos) + 16, v)) : Math.max(0, Math.min(count - 1, v))
        dir = v < target ? -1 : 1
        glide = true; target = v; pos = v
    }
    property int dir: 1
    function step(n) { aim(target + n) }
    function jump(r) {
        if (!count || leaving) return
        if (!loop) { aim(r); return }
        const c = Math.round(pos), now = c > seam ? offB : offA, to = c + half * 2
        offA = now; seam = c + half - 1; offB = r - to
        dir = 1; glide = true; target = to; pos = to
    }
    function lucky() {
        if (count < 2) return
        let r = Math.floor(Math.random() * (count - 1))
        if (r >= real(target)) r++
        jump(r)
    }
    // шов позаду й за краєм: далі стрічка знову суцільна, гортати можна будь-куди
    function heal() { if (seam < 1000000 && Math.round(pos) - half > seam) { offA = offB; seam = 1000000 } }
    function love() { if (!leaving && !hand.dragging) Favs.toggle(focus1) }
    function tab(v) {
        web.shut()
        if (v === tabNow || leaving || hand.dragging) return
        swap = true; tabNow = v; swap = false
        deal.restart()
    }
    // щойно завантажена: стаємо на неї, тло одразу показує
    function landOn(path) { waiting = path; web.shut(); swap = true; tabNow = "net"; swap = false; arrive() }
    property string waiting: ""
    function arrive() { if (!waiting) return; const at = list.indexOf(waiting); if (at < 0) return; held = waiting; waiting = ""; locate(); deal.restart() }
    property bool swap: false
    property int where: 0
    property string held: ""
    function locate() {
        if (leaving) return
        // теку змінили, поки гортаємо: лишаємось на тій самій картинці
        let at = list.indexOf(held)
        // картинку прибрали: стаємо на ту, що тепер на її місці
        if (at < 0) at = held && !swap ? Math.min(where, list.length - 1) : list.indexOf(cfg.wallpaper)
        at = Math.max(0, at)
        glide = false; seam = 1000000; offA = 0; offB = 0; target = at; pos = at; where = at
        if (list.length) held = list[at]
    }
    onListChanged: locate()
    function read() {
        const l = []
        for (let i = 0; i < files.count; i++) l.push(files.get(i, "filePath"))
        if (l.join("\n") === all.join("\n")) return
        if (all.length) Thumbs.warm(folder)
        all = l
        arrive()
    }
    Pics { id: files; dir: deck.folder; onCountChanged: deck.read(); onStatusChanged: if (status === FolderListModel.Ready) deck.read() }
    FrameAnimation {
        property real last: 0
        running: Math.abs(deck.pos - deck.target) > 0.002 || Math.abs(deck.lean) > 0.002 || hand.dragging
        onRunningChanged: { last = deck.pos; if (!running) deck.heal() }
        onTriggered: {
            const dt = Math.max(0.001, Math.min(0.05, frameTime)), v = (deck.pos - last) / dt
            last = deck.pos
            // картки їдуть під нерухомою мишею
            if (hand.containsMouse && !hand.dragging) deck.hot = hand.hit(hand.mouseX, hand.mouseY)
            deck.lean += (Math.max(-0.42, Math.min(0.42, v * 0.032)) - deck.lean) * Math.min(1, dt * 13)
        }
    }

    // ---- поява й вихід
    property real intro: 0
    property real outro: 0
    property real veil: 0
    property bool leaving: false
    property bool chosen: false         // виходимо зі шпалерою, а не через Esc
    property bool flown: false
    NumberAnimation on intro { from: 0; to: 1; duration: 820 }
    property real dealt: 0              // роздача карток: на початку й на кожній вкладці
    NumberAnimation { id: deal; target: deck; property: "dealt"; from: 0; to: 1; duration: 820; running: true }
    NumberAnimation { id: fly; target: deck; property: "outro"; to: 1; duration: deck.chosen ? 520 : 260; easing.type: deck.chosen ? Easing.InOutCubic : Easing.InCubic; onFinished: { deck.flown = true; deck.end() } }
    NumberAnimation { id: fade; target: deck; property: "veil"; to: 1; duration: deck.chosen ? 220 : 260; easing.type: Easing.OutCubic; onFinished: deck.gone() }
    Timer { id: late; interval: 2600; onTriggered: { deck.flown = true; deck.settled = true } }
    onSettledChanged: end()
    // тло знімаємо, лише коли під ним уже нова шпалера: інакше блимне стара
    function end() { if (chosen && flown && settled && !fade.running) fade.start() }
    function leave() {
        if (leaving) return
        leaving = true
        if (tinted) changed("_matugen", true)
        fly.start(); fade.start()
    }
    function apply() {
        if (leaving || !focus1) return
        if (focus1 === cfg.wallpaper) { closed(); return }
        leaving = true; chosen = true
        want.stop(); hop = ""; pump()
        fly.start(); late.start()
        applied(focus1)
    }
    property bool tinted: false         // кольори ввімкнули тут, а шпалеру не міняли

    // ---- жива шпалера позаду
    property string hop: ""
    function url(p) { return p ? "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
    function pump() {
        if (back.busy && !chosen) return
        const to = hop || focus1
        hop = ""
        if (to) back.source = url(to)
    }
    // показати перехід: до сусідньої шпалери й назад
    function tryOut() { hop = pathAt(target + (loop || target < count - 1 ? 1 : -1)); if (!back.busy) pump() }
    onFocus1Changed: want.restart()
    onTargetChanged: { const p = pathAt(target); if (p) { held = p; where = real(target) } }
    Timer { id: want; interval: 170; onTriggered: deck.pump() }
    WallFx {
        id: back
        anchors.fill: parent
        kind: deck.cfg.wallAnim; ms: Math.min(900, deck.cfg.wallAnimMs); accent: deck.cfg.color1
        origin: Qt.point(0.5, deck.mid / Math.max(1, deck.height))
        // спершу під вікном та сама шпалера, що й на столі
        source: deck.url(deck.cfg.wallpaper)
        Component.onCompleted: source = deck.url(deck.cfg.wallpaper)
        onBusyChanged: if (!busy) deck.pump()
        readonly property bool ready: busy || front.status === Image.Ready
        property real come: ready ? 1 : 0
        Behavior on come { NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } }
        opacity: come * (1 - deck.veil)
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 0.62
        opacity: Math.min(1, deck.intro * 2) * (1 - deck.outro)
        gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#b0000000" } }
    }

    // ---- картки
    readonly property real mid: height - 318
    readonly property int thin: 150
    readonly property int wide: 480
    readonly property int gap: 16
    function place(d) { const a = Math.abs(d), s = d < 0 ? -1 : 1, one = (thin + wide) / 2 + gap; return s * (a < 1 ? a * one : one + (a - 1) * (thin + gap)) }
    property int hot: -1000000
    Repeater {
        model: deck.slots
        WallCard {
            id: c
            required property int index
            readonly property int at: index + deck.slots * Math.round((Math.round(deck.pos) - index) / deck.slots)
            readonly property real d: at - deck.pos
            readonly property real f: Math.max(0, 1 - Math.abs(d))
            readonly property bool main: at === deck.target
            readonly property real grow: main && deck.chosen ? deck.outro : 0
            // картки злітають знизу по черзі, від середини до країв
            readonly property real t: Math.max(0, Math.min(1, deck.dealt * 1.9 - Math.min(6, Math.abs(d)) * 0.15))
            readonly property real up: { const q = t - 1; return 1 + 2.4 * q * q * q + 1.4 * q * q }
            property real lift: at === deck.hot && !deck.leaving && !main ? 1 : 0
            Behavior on lift { NumberAnimation { duration: 200 * Load.k; easing.type: Easing.OutCubic } }
            path: deck.pathAt(at)
            visible: path !== "" && opacity > 0 && Math.abs(mx - deck.width / 2) < deck.width / 2 + 260
            z: main ? 2 : 1
            box: Qt.size((deck.thin + (deck.wide - deck.thin) * f) * (1 - grow) + deck.width * 1.05 * grow,
                         (290 + 50 * f + 12 * lift) * (1 - grow) + deck.height * 1.05 * grow)
            skew: (0.17 + deck.lean) * (1 - grow)
            mx: deck.width / 2 + deck.place(d) * (1 + (deck.chosen && !main ? deck.outro * 1.6 : 0)) + (deck.chosen && !main ? (d < 0 ? -1 : 1) * deck.outro * 420 : 0)
            my: (deck.mid - 14 * lift + (1 - up) * 460 + (deck.leaving && !deck.chosen ? deck.outro * (340 + 40 * Math.abs(d)) : 0)) * (1 - grow) + deck.height / 2 * grow
            light: 0.58 + 0.42 * Math.max(f, lift * 0.8)
            glow: f * f * (1 - grow)
            shift: Math.max(-1, Math.min(1, d / 4))
            accent: deck.cfg.color1
            loved: Favs.has(path); near: deck.leaving ? 0 : f * f
            opacity: main && deck.chosen ? 1 - Math.pow(grow, 1.5) : deck.leaving ? 1 - deck.outro : Math.min(1, t * 3) * (1 - deck.away)
        }
    }

    // ---- миша: тягнути, крутити, натискати
    MouseArea {
        id: hand
        anchors.fill: parent; hoverEnabled: true; enabled: !deck.leaving
        cursorShape: dragging ? Qt.ClosedHandCursor : deck.hot > -1000000 ? Qt.PointingHandCursor : Qt.ArrowCursor
        property real from: 0
        property real base: 0
        property real seen: 0
        property real fast: 0
        property real when: 0
        property bool dragging: false
        property real wheelSum: 0
        function hit(x, y) {
            const q = y - deck.mid
            if (Math.abs(q) > 170 || !deck.count) return -1000000
            const c = Math.round(deck.pos)
            for (let v = c - deck.half - 1; v <= c + deck.half + 1; v++) {
                const d = v - deck.pos, w = deck.thin + (deck.wide - deck.thin) * Math.max(0, 1 - Math.abs(d))
                if (Math.abs(x + q * 0.17 - deck.width / 2 - deck.place(d)) <= w / 2 + deck.gap / 2) return deck.pathAt(v) ? v : -1000000
            }
            return -1000000
        }
        // серце на головній картці
        function onHeart(x, y) { const r = 24, q = y - (deck.mid - 134), p = x - (deck.width / 2 + deck.wide / 2 - 36 + 134 * 0.17); return Math.abs(deck.pos - deck.target) < 0.05 && p * p + q * q < r * r }
        onPressed: e => { from = e.x; base = deck.pos; seen = e.x; fast = 0; when = Date.now() }
        onPositionChanged: e => {
            if (pressed && !dragging && Math.abs(e.x - from) > 10 && deck.count && Math.abs(e.y - deck.mid) < 230) { dragging = true; from = e.x; base = deck.pos; deck.glide = false }
            if (dragging) {
                const now = Date.now(), dt = Math.max(1, now - when)
                fast = fast * 0.6 + (seen - e.x) / dt * 0.4; seen = e.x; when = now
                let v = base + (from - e.x) / (deck.thin + deck.gap)
                if (!deck.loop) v = Math.max(-0.4, Math.min(deck.count - 0.6, v))
                deck.pos = v
                const near = Math.round(v), lim = deck.loop ? near : Math.max(0, Math.min(deck.count - 1, near))
                if (lim !== deck.target) { deck.dir = lim < deck.target ? -1 : 1; deck.target = lim }
            } else deck.hot = hit(e.x, e.y)
        }
        function drop() { if (!dragging) return; dragging = false; deck.aim(Math.round(deck.pos + (Date.now() - when < 60 ? fast * 2.2 : 0))) }
        onCanceled: drop()
        onReleased: e => {
            if (dragging) { drop(); return }
            if (deck.count && onHeart(e.x, e.y)) { Sfx.pick(); deck.love(); return }
            const v = hit(e.x, e.y)
            if (v > -1000000) { if (v === deck.target) deck.apply(); else { Sfx.pick(); deck.aim(v) } }
            else if (e.y < deck.mid - 220 && Math.abs(e.x - from) < 10) deck.closed()
        }
        onExited: deck.hot = -1000000
        onWheel: e => {
            wheelSum -= e.angleDelta.y || e.angleDelta.x
            const n = Math.trunc(wheelSum / 120)
            if (n) { wheelSum -= n * 120; deck.step(n) }
        }
    }

    // ---- клавіші
    focus: true
    Component.onCompleted: { Thumbs.warm(folder); Favs.check(folder); forceActiveFocus() }
    Keys.onPressed: e => {
        e.accepted = true
        if (e.key === Qt.Key_Left) step(-1)
        else if (e.key === Qt.Key_Right) step(1)
        else if (e.key === Qt.Key_PageUp) step(-5)
        else if (e.key === Qt.Key_PageDown) step(5)
        else if (e.key === Qt.Key_Home) jump(0)
        else if (e.key === Qt.Key_End) jump(count - 1)
        else if (e.key === Qt.Key_Up) bar.turn(-1)
        else if (e.key === Qt.Key_Down) bar.turn(1)
        else if (e.key === Qt.Key_Space) { if (!e.isAutoRepeat) lucky() }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (!e.isAutoRepeat) apply() }
        else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { if (!e.isAutoRepeat) { Sfx.pick(); const t = ["all", "loved", "net"]; tab(t[(t.indexOf(tabNow) + (e.key === Qt.Key_Tab ? 1 : 2)) % 3]) } }
        else if (e.key === Qt.Key_Slash || (e.key === Qt.Key_S && !e.isAutoRepeat)) ask.forceActiveFocus()
        else if (e.key === Qt.Key_F || e.nativeScanCode === 41) { if (!e.isAutoRepeat && focus1) { Sfx.pick(); love() } }   // за місцем клавіші: розкладка не заважає
        else if (e.key === Qt.Key_Escape) closed()
        else e.accepted = false
    }

    WallBar {
        id: bar
        deck: deck
        anchors.horizontalCenter: parent.horizontalCenter
        visible: deck.count > 0 && opacity > 0
        y: parent.height - 92 + 130 * deck.outro
        scale: Math.min(1, (parent.width - 32) / width)
        opacity: (1 - deck.outro) * (1 - deck.away)
        transform: Appear { from: 120; delay: 260 }
    }

    // вкладки над стрічкою
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: (web.on ? deck.height - 84 : deck.mid - 244) - 40 * deck.outro; Behavior on y { enabled: !deck.leaving; NumberAnimation { duration: 380 * Load.k; easing.type: Easing.OutCubic } }
        width: tabs.width + 8 + ask.parent.width + 6; height: 50; radius: 25; color: Theme.alt("#000000", Theme.bg); opacity: 1 - deck.outro
        transform: Appear { from: 60; delay: 200 }
        MouseArea { anchors.fill: parent }
        Segment { id: tabs; x: 4; anchors.verticalCenter: parent.verticalCenter; color: "transparent"; cfg: deck.cfg; value: web.on ? "" : deck.tabNow; model: [[L.t("Усі"), "all"], [L.t("Улюблені"), "loved"], [L.t("З інтернету"), "net"]]; onPicked: v => deck.tab(v) }
        Rectangle {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            width: ask.activeFocus || ask.text || web.on ? 300 : 176; height: 38; radius: 19; color: Theme.fade(ask.activeFocus ? 0.16 : 0.09); border { width: ask.activeFocus ? 2 : 0; color: deck.cfg.color1 }
            Behavior on width { NumberAnimation { duration: 280 * Load.k; easing.type: Easing.OutCubic } }
            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "search"; opacity: 0.6 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: ask.forceActiveFocus() }
            TextInput {
                id: ask
                font.family: Theme.face; font.pixelSize: 14
                KeySound {}
                x: 38; width: parent.width - 72; anchors.verticalCenter: parent.verticalCenter; clip: true; selectByMouse: true; maximumLength: 80
                color: Theme.text; selectionColor: deck.cfg.color1; selectedTextColor: Theme.bg
                Keys.onReturnPressed: web.find(text)
                Keys.onEnterPressed: web.find(text)
                Keys.onEscapePressed: { if (text) text = ""; else { web.shut(); deck.forceActiveFocus() } }
                onTextChanged: if (text.trim().length > 1) soon.restart(); else { soon.stop(); web.shut() }
                Timer { id: soon; interval: 700; onTriggered: web.find(ask.text) }
                T { visible: !ask.text; text: L.t("Знайти в інтернеті"); font.pixelSize: 14; opacity: 0.5 }
            }
            Icon { visible: ask.text !== ""; x: parent.width - 29; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; name: "x"; opacity: 0.6; MouseArea { anchors.fill: parent; anchors.margins: -9; onClicked: { ask.text = ""; web.shut(); deck.forceActiveFocus() } } }
        }
    }
    WallWeb {
        id: web
        cfg: deck.cfg; folder: deck.folder
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(1240, parent.width - 48); y: 72; height: parent.height - 72 - 104
        opacity: (on ? 1 : 0) * (1 - deck.outro)
        onSaved: path => { ask.text = ""; deck.forceActiveFocus(); deck.landOn(path) }
    }

    // улюблених ще нема
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: deck.mid - height / 2; visible: deck.loved && deck.count === 0
        width: Math.max(none.implicitWidth, 260) + 72; height: 176; radius: 34; color: Theme.alt("#000000", Theme.bg); opacity: 1 - deck.outro
        MouseArea { anchors.fill: parent }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 26; width: 34; height: 34; name: "heart"; tint: deck.cfg.color1 }
        T { id: none; anchors.horizontalCenter: parent.horizontalCenter; y: 76; text: L.t("Натисни серце на картці або клавішу F"); font.pixelSize: 15 }
        Btn { anchors.horizontalCenter: parent.horizontalCenter; y: 116; cfg: deck.cfg; on: true; label: L.t("До всіх шпалер"); onClicked: deck.tab("all") }
    }

    // з інтернету ще нічого
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: deck.mid - height / 2; visible: deck.tabNow === "net" && deck.count === 0 && !web.on
        width: Math.max(bare.implicitWidth, 260) + 72; height: 176; radius: 34; color: Theme.alt("#000000", Theme.bg); opacity: 1 - deck.outro
        MouseArea { anchors.fill: parent }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 26; width: 34; height: 34; name: "globe"; tint: deck.cfg.color1 }
        T { id: bare; anchors.horizontalCenter: parent.horizontalCenter; y: 76; text: L.t("Знайди щось: вибране завантажиться й лишиться тут"); font.pixelSize: 15 }
        Btn { anchors.horizontalCenter: parent.horizontalCenter; y: 116; cfg: deck.cfg; on: true; icon: "search"; label: L.t("Шукати"); onClicked: ask.forceActiveFocus() }
    }

    // порожня тека
    Rectangle {
        anchors.centerIn: parent; visible: deck.tabNow === "all" && deck.count === 0 && files.status !== FolderListModel.Loading
        width: Math.max(hint.implicitWidth, 260) + 72; height: 148; radius: 34; color: Theme.alt("#000000", Theme.bg); opacity: 1 - deck.outro
        transform: Appear { from: 40 }
        T { id: hint; anchors.horizontalCenter: parent.horizontalCenter; y: 36; text: L.t("Поклади картинки в ") + deck.folder; font.pixelSize: 15 }
        Btn { anchors.horizontalCenter: parent.horizontalCenter; y: 82; cfg: deck.cfg; on: true; icon: "folder"; label: L.t("Відкрити теку"); onClicked: { deck.closed(); deck.changed("_wallFolder", true) } }
    }
}
