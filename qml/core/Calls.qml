pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// дзвінки для острова. Про дзвінок кажуть двоє: сповіщення (телефон через KDE Connect, месенджери) і вікно дзвінка Telegram.
// Розмова почалась, коли месенджер узяв мікрофон
Singleton {
    id: c
    property var cfg
    readonly property bool on: cfg?.evCall === true
    property var ring: null         // { who, app, icon, yes, no, hush, open }
    property var note: null         // сповіщення цього дзвінка: окремою карткою його не показуємо
    property string talk: ""        // з ким чи де розмова
    property real since: 0
    signal ended(string who, int sec)
    onOnChanged: if (!on) drop()

    readonly property var chats: /telegram|discord|vesktop|webcord|signal|whatsapp|element|viber|zoom|teams|skype|slack|mumble|jitsi|wire|webrtc|linphone|kdeconnect|kde connect|gsconnect|valent/i
    readonly property var words: /incoming (\w+ )?call|is calling|calling you|вхідн\S+ (\S+ )?(дзвін|виклик)|дзвонить|телефонує|входящий (\S+ )?(звонок|вызов)|звонит|eingehender (\S+ )?anruf|ruft (dich |sie )?an|llamada (\S+ )?entrante|est[aá] llamando|te llama|po[łl]ączenie przychodzące|dzwoni/i
    readonly property var yes: /accept|answer|pick.?up|прийн|відпов|принять|ответ|annehm|acept|contest|odbierz/i
    readonly property var no: /reject|decline|dismiss|hang|ignore|відхил|скинути|відклон|отклон|сброс|ablehn|auflegen|rechaz|colgar|odrzu/i
    readonly property var still: /mute|silence|без звуку|вимкнути звук|stumm|silenci|wycisz/i

    function plain(t) { return String(t ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim() }
    // true: це дзвінок, острів про нього вже каже
    function heard(n) {
        if (!on) return false
        const kind = String(n.hints?.["category"] ?? ""), sum = plain(n.summary), body = plain(n.body), from = n.appName + " " + n.desktopEntry
        if (/^call\.(ended|unanswered)/.test(kind)) { drop(); return false }
        // довгий текст із цими словами це звичайне повідомлення
        if (!/^call/.test(kind) && !(chats.test(from) && (words.test(sum) && sum.length < 90 || words.test(body) && body.length < 60))) return false
        const find = r => n.actions.find(a => a.identifier !== "default" && (r.test(a.text) || r.test(a.identifier))) ?? null
        const rest = words.test(sum) ? body && !words.test(body) ? body : sum.replace(/^.*?(from|від|от|von|de|od)\s+/i, "") : sum
        drop()
        note = n
        ring = { who: rest || n.appName, app: n.appName, yes: find(yes), no: find(no), hush: find(still), open: n.actions.find(a => a.identifier === "default") ?? null, win: n.desktopEntry }
        tired.restart()
        return true
    }
    Connections { target: c.note; ignoreUnknownSignals: true; function onClosed() { c.note = null; c.ring = null } }
    Timer { id: tired; interval: 60000; onTriggered: c.drop() }
    function drop() { const n = note; note = null; ring = null; tired.stop(); if (n) n.dismiss() }
    function press(a) { const n = note; note = null; ring = null; tired.stop(); a.invoke(); if (n && n.tracked && !n.resident) n.dismiss() }
    function show() {
        const r = ring
        if (!r) return
        if (r.toplevel) r.toplevel.wayland?.activate()
        else if (r.open) press(r.open)
        else { const k = String(r.win || r.app).toLowerCase(), w = Wm.toplevels.values.find(t => t.wayland?.appId && (t.wayland.appId.toLowerCase().indexOf(k) >= 0 || k.indexOf(t.wayland.appId.toLowerCase()) >= 0)); w?.wayland.activate() }
    }

    // ── Telegram: окреме вікно з ім'ям, і водночас він грає гудки ──
    readonly property var panes: !on ? [] : Wm.toplevels.values.filter(t => /telegram|ayugram|64gram/i.test(t.wayland?.appId ?? "") && t.title && !/telegram|ayugram|64gram|media viewer|перегляд|просмотр|medien|visor|podgląd/i.test(t.title) && !t.wayland?.fullscreen)
    readonly property var pane: panes.length && Wm.toplevels.values.some(t => t !== panes[0] && t.wayland?.appId === panes[0].wayland?.appId) ? panes[0] : null
    readonly property var outs: !pane ? [] : Pipewire.linkGroups.values.filter(l => l.source?.isStream && l.source.audio)
    PwObjectTracker { objects: c.outs.map(l => l.source) }
    function label(n) { return [n?.properties?.["application.name"], n?.properties?.["application.process.binary"], n?.name].filter(x => x).join(" ") }
    readonly property bool tones: outs.some(l => /telegram|ayugram|64gram/i.test(label(l.source)))
    readonly property bool dial: pane !== null && tones && talk === ""
    onDialChanged: if (dial) { if (!ring) { ring = { who: pane.title, app: "Telegram", toplevel: pane, yes: null, no: null, hush: null }; tired.restart() } }
    onPaneChanged: if (!pane && ring?.toplevel) { ring = null; tired.stop() }

    // ── розмова ──
    readonly property var mics: on ? Pipewire.linkGroups.values.filter(l => l.source && l.target && !l.source.isStream && !l.source.isSink && l.source.audio && l.target.isStream) : []
    PwObjectTracker { objects: c.mics.concat(c.mics.map(l => l.target)) }
    readonly property string live: {
        for (const l of mics) {
            if (l.state !== PwLinkState.Active) continue
            const n = label(l.target)
            // голосове в Telegram теж бере мікрофон, тому там потрібне ще й вікно дзвінка
            if (/telegram|ayugram|64gram/i.test(n)) { if (pane) return pane.title; continue }
            if (chats.test(n)) return /webrtc/i.test(n) ? "Discord" : (l.target.properties?.["application.name"] || n.split(" ")[0]).replace(/^./, x => x.toUpperCase())
        }
        return ""
    }
    onLiveChanged: settle.restart()
    // коротке зникнення потоку (зміна мікрофона) розмову не рве
    Timer { id: settle; interval: c.live ? 400 : 2500; onTriggered: {
        if (c.live && !c.talk) { const r = c.ring; c.since = Date.now(); c.talk = r?.toplevel ? r.who : c.live; c.ring = null; tired.stop() }
        else if (!c.live && c.talk) { const w = c.talk; c.talk = ""; c.ended(w, Math.round((Date.now() - c.since - 2500) / 1000)) }
    } }
}
