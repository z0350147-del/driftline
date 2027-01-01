import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// знімки й запис екрана: вікно вибору, відлік, картка результату, рамка запису
Scope {
    id: cap
    property var cfg
    property var tools
    property var locker             // на екрані блокування вибору області немає: лише весь екран
    signal changed(string key, var value)
    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR")
    readonly property string still: dir + "/driftline-shot.ppm"
    property var screen: Quickshell.screens[0]
    property real ratio: 1
    property bool up: false
    property bool video: false
    property string quick
    property int stamp: 0
    property rect ring: Qt.rect(0, 0, 0, 0)     // область, яку пишемо

    // ── відкрити: спершу застиглий кадр і список вікон, потім вікно ──
    function start(isVideo, fast) {
        if (locker.locked) { if (!isVideo) full(); return }
        if (up || pane.up || grab.running || count.left > 0) return
        if (isVideo && tools.recording) { tools.stop(); return }
        video = isVideo; quick = fast ?? ""; aim()
        const seen = card.open; card.open = false
        grab.command = ["sh", "-c", `sleep $1; grim -o "$2" -t ppm "$3" && shift 3 && "$@" -j clients && echo "@@" && "$@" -j monitors`, "sh", seen ? "0.45" : "0.02", screen.name, still].concat(Wm.ctl)
        grab.running = true
    }
    function aim() { screen = Quickshell.screens.find(s => s.name === Wm.focusedMonitor?.name) ?? Quickshell.screens[0] }
    Process {
        id: grab
        stdout: StdioCollector { onStreamFinished: {
            const p = text.split("@@"); if (p.length < 2) { cap.tools.told("shot", L.t("Знімок не вдався"), "✕"); return }
            const m = JSON.parse(p[1]).find(o => o.name === cap.screen.name), on = [m.activeWorkspace.id, m.specialWorkspace.id].filter(n => n)
            cap.ratio = m.scale * Screens.of(cap.screen)
            view.wins = JSON.parse(p[0]).filter(w => w.mapped && !w.hidden && on.indexOf(w.workspace.id) >= 0).sort((a, b) => (b.workspace.id < 0) - (a.workspace.id < 0) || b.floating - a.floating || a.focusHistoryID - b.focusHistoryID)
                .map(w => { const f = Screens.of(cap.screen), wx = (w.at[0] - m.x) / f, wy = (w.at[1] - m.y) / f, x = Math.max(0, wx), y = Math.max(0, wy); return { x: x, y: y, w: Math.min(cap.screen.width, wx + w.size[0] / f) - x, h: Math.min(cap.screen.height, wy + w.size[1] / f) - y, name: w.class } }).filter(w => w.w > 10 && w.h > 10)
            cap.stamp++; cap.up = true; Qt.callLater(() => view.begin(cap.video, cap.quick))
        } }
    }
    function close() { view.shown = false; hide.restart() }
    Timer { id: hide; interval: 300; onTriggered: if (!view.shown && !view.busy) cap.up = false }

    PanelWindow {
        id: win
        screen: cap.screen; visible: cap.up
        // монітор із цим вікном від’єднали: стан скидаємо, інакше вікно більше не відкриється
        onBackingWindowVisibleChanged: if (!backingWindowVisible && cap.up) { view.shown = false; cap.up = false }
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over; color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "driftline-capture"
        WlrLayershell.keyboardFocus: cap.up && view.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        CaptureView {
            id: view
            anchors.fill: parent; cfg: cap.cfg; ratio: cap.ratio; focus: true
            shot: cap.up ? "file://" + cap.still + "?" + cap.stamp : ""
            onCancelled: cap.close()
            onChanged: (k, x) => cap.changed(k, x)
            onLanded: { if (cap.ready) cap.show(); else cap.waiting = true; hide.restart() }
            onTake: (action, a) => {
                const secs = view.wait
                if (secs > 0 || action === "record") cap.close(); else if (action === "text" || action === "edit") cap.close()
                cap.job = { action: action, x: a.x, y: a.y, w: a.width, h: a.height }
                cap.ready = false; cap.waiting = false
                if (secs > 0) { count.left = secs; count.start() } else cap.run(false)
            }
        }
    }

    // ── відлік ──
    Timer { id: count; property int left: 0; interval: 1000; repeat: true; onTriggered: { left--; if (left <= 0) { stop(); after.start() } } }
    Timer { id: after; interval: 280; onTriggered: cap.run(true) }     // цифра встигає зникнути з екрана
    PanelWindow {
        screen: cap.screen; visible: count.left > 0
        implicitWidth: 220; implicitHeight: 220; exclusiveZone: Screens.over; color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "driftline-capture"
        Rectangle {
            anchors.centerIn: parent; width: 180; height: 180; radius: 90; color: "#e6000000"; border { width: 4; color: cap.cfg.color1 }
            Text { id: digit; anchors.centerIn: parent; anchors.verticalCenterOffset: -8; text: count.left; color: "#ffffff"; font { pixelSize: 84; bold: true }
                onTextChanged: beat.restart()
                NumberAnimation { id: beat; target: digit; property: "scale"; from: 1.6; to: 1; duration: 420; easing.type: Easing.OutBack } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 134; text: L.t("клац: скасувати"); color: "#99ffffff"; font.pixelSize: 11 }
            MouseArea { anchors.fill: parent; onClicked: { count.stop(); count.left = 0 } }
        }
    }

    // ── виконати ──
    property var job: null
    property bool ready: false      // файл готовий
    property bool waiting: false    // політ скінчився, чекаємо файл
    property var made: null
    function run(live) {
        const j = job
        if (j.action === "record") {
            const all = j.w >= screen.width && j.h >= screen.height
            // кодувальник любить парні розміри
            const f = Screens.of(screen), even = v => 2 * Math.floor(Math.round(v * f) / 2), w = even(j.w), h = even(j.h)
            ring = all ? Qt.rect(0, 0, 0, 0) : Qt.rect(j.x, j.y, w / f, h / f)
            tools.record(all ? "" : w + "x" + h + "+" + Math.round(screen.x + j.x * f) + "+" + Math.round(screen.y + j.y * f), screen.name); return
        }
        const k = ratio, geo = Math.round(j.w * k) + "x" + Math.round(j.h * k) + "+" + Math.round(j.x * k) + "+" + Math.round(j.y * k)
        maker.command = ["sh", "-c", `
            what=$1 src=$2 geo=$3 run=$4
            [ "$5" = live ] && { grim -o "$6" -t ppm "$src" || exit 1; }
            tmp=$run/driftline-crop.png
            magick "$src" -crop "$geo" +repage -define png:compression-level=4 "$tmp" || exit 1
            case $what in
              save) d=$8/Screenshots; mkdir -p "$d"; f=$d/$(date +%F_%H-%M-%S).png; [ -e "$f" ] && f=$d/$(date +%F_%H-%M-%S-%N).png
                    cp "$tmp" "$f" && wl-copy -t image/png < "$tmp" >/dev/null 2>&1; echo "file $f";;
              copy) wl-copy -t image/png < "$tmp" >/dev/null 2>&1; echo copied;;
              edit) echo "edit $tmp";;
              text) l=$(tesseract --list-langs 2>/dev/null | grep -xE 'ukr|eng|deu|spa|pol' | paste -sd+)
                    x=$(magick "$tmp" -resize "$7" "$run/driftline-text.png" && tesseract "$run/driftline-text.png" - -l "\${l:-eng}" 2>/dev/null)
                    rm -f "$run/driftline-text.png"; [ -n "$(printf %s "$x" | tr -d '[:space:]')" ] || { echo none; exit; }
                    printf %s "$x" | wl-copy >/dev/null 2>&1; echo text;;
            esac`, "sh", j.action, still, geo, dir, live ? "live" : "still", screen.name, j.w * j.h * k * k > 700000 ? "100%" : "200%", Dirs.pics]
        if (j.action === "text") tools.told("text", L.t("Читаю текст"), "…")
        landLate = live; maker.running = true
    }
    property bool landLate: false
    Process {
        id: maker
        stdout: StdioCollector { onStreamFinished: {
            const r = text.trim(), j = cap.job
            if (cap.locker.locked) { cap.locker.shot(r.startsWith("file ")); return }
            if (r === "text") cap.tools.told("text", L.t("Текст скопійовано"), "✓")
            else if (r === "none") cap.tools.told("text", L.t("Тексту не видно"), "✕")
            else if (r.startsWith("edit ")) cap.draw(r.slice(5), "")
            else if (r.startsWith("file ") || r === "copied") {
                cap.made = { file: r === "copied" ? "" : r.slice(5), thumb: cap.dir + "/driftline-crop.png", text: r === "copied" ? L.t("Скопійовано") : L.t("Збережено"), video: false, w: j.w, h: j.h, at: Date.now() }
                cap.ready = true
                if (cap.waiting || cap.landLate) cap.show()
            } else cap.tools.told("shot", L.t("Знімок не вдався"), "✕")
        } }
    }
    // весь екран одразу, без вікна вибору
    function full() {
        const shut = locker.locked
        if (up && !shut || maker.running || after.running) return
        aim(); job = { action: "save", x: 0, y: 0, w: screen.width, h: screen.height }; ratio = (Wm.focusedMonitor?.scale ?? 1) * Screens.of(screen)
        const seen = card.open; card.open = false; ready = false; waiting = false
        // показаний пароль у знімок не потрапляє
        const bare = shut && locker.peek; if (bare) locker.peek = false
        if (seen || bare) after.start(); else run(true)
    }
    function show() { waiting = false; card.d = made; card.open = true; card.again() }
    // ── малювати на знімку ──
    function draw(from, to) { if (!locker.locked) { pane.up = true; Qt.callLater(() => studio.begin(from, to)) } }
    PanelWindow {
        id: pane
        property bool up: false
        screen: cap.screen; visible: up
        onBackingWindowVisibleChanged: if (!backingWindowVisible && up) { studio.shown = false; up = false }
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over; color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "driftline-capture"
        WlrLayershell.keyboardFocus: up && studio.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        ShotEditor {
            id: studio
            anchors.fill: parent; cfg: cap.cfg; dpr: cap.ratio; focus: true
            onClosed: pane.up = false
            onFailed: cap.tools.told("shot", L.t("Не вдалося зберегти"), "✕")
            onDone: (file, kept, w, h) => { cap.made = { file: file, thumb: cap.dir + "/driftline-drawn.png", text: kept ? L.t("Збережено") : L.t("Скопійовано"), video: false, w: w, h: h, at: Date.now() }; cap.show() }
        }
    }
    // ── запис скінчився ──
    Connections { target: cap.tools; function onRecorded(file) { cap.ring = Qt.rect(0, 0, 0, 0); film.file = file; film.running = true } }
    Process {
        id: film
        property string file
        command: ["sh", "-c", 't=$2/driftline-film.jpg; ffmpeg -v error -y -ss 0.3 -i "$1" -frames:v 1 "$t" 2>/dev/null || ffmpeg -v error -y -i "$1" -frames:v 1 "$t"; magick identify -format "%w %h" "$t"', "sh", film.file, cap.dir]
        stdout: StdioCollector { onStreamFinished: { const n = text.trim().split(" ").map(Number); cap.made = { file: film.file, thumb: cap.dir + "/driftline-film.jpg", text: L.t("Відео готове"), video: true, w: n[0] || 16, h: n[1] || 9, at: Date.now() }; cap.show() } }
    }

    // ── картка ──
    PanelWindow {
        screen: cap.screen; visible: card.open || linger.running
        onBackingWindowVisibleChanged: if (!backingWindowVisible && card.open) card.open = false
        anchors { right: true; bottom: true }
        implicitWidth: 348; implicitHeight: 300; exclusiveZone: Screens.over; color: "transparent"
        // не item: картка виїжджає через Translate, і зона лишалась би там, де вона стартувала, тобто за краєм
        mask: HotZone { b: card.open ? card : null }
        WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "driftline-capture"
        ShotCard {
            id: card
            x: parent.width - width - 24; y: parent.height - height - 24; cfg: cap.cfg
            onOpenChanged: if (!open) linger.restart()
            onAct: w => {
                const f = d?.file ?? ""
                if (w === "open") Screens.run(["xdg-open", f])
                else if (w === "folder") Screens.folder(f.slice(0, f.lastIndexOf("/")))
                else if (w === "edit") cap.draw(f, f)
                else if (w === "delete") Quickshell.execDetached(["gio", "trash", f])
                open = false
            }
        }
        Timer { id: linger; interval: 460 }
    }

    // ── рамка довкола області, яку пишемо (зовні, тому у відео не потрапляє) ──
    PanelWindow {
        screen: cap.screen; visible: cap.tools.recording && cap.ring.width > 0
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over; color: "transparent"; mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "driftline-capture"
        Rectangle {
            x: cap.ring.x - 5; y: cap.ring.y - 5; width: cap.ring.width + 10; height: cap.ring.height + 10; radius: 6; color: "transparent"; border { width: 3; color: "#ff453a" }
            SequentialAnimation on opacity { running: cap.tools.recording && cap.ring.width > 0; loops: Animation.Infinite; NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine } }
        }
    }
}
