import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// стан нових віджетів: живе окремо, тому зміна вигляду його не скидає
Scope {
    id: x
    property var s

    // ── фокус: 25 хвилин роботи, 5 перерви ──
    property bool focusOn: false
    property bool focusRest: false
    readonly property int focusFull: focusRest ? 300 : 1500
    property int focusLeft: 1500
    property real focusEnd: 0
    function focusToggle() { if (!focusOn) focusEnd = Date.now() + focusLeft * 1000; focusOn = !focusOn }
    function focusReset() { focusOn = false; focusRest = false; focusLeft = 1500 }
    Timer {
        interval: 1000; repeat: true; running: x.focusOn
        onTriggered: {
            x.focusLeft = Math.max(0, Math.round((x.focusEnd - Date.now()) / 1000))
            if (x.focusLeft > 0) return
            x.focusRest = !x.focusRest; x.focusLeft = x.focusFull; x.focusEnd = Date.now() + x.focusLeft * 1000
            Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("Таймер для роботи"), x.focusRest ? L.t("Час перепочити 5 хвилин") : L.t("Перерва скінчилась, до роботи")])
        }
    }

    // ── хто займає пам'ять: питають віджети, поки їх видно, а кілька разом питають один раз ──
    property var mem: null
    property real memAt: 0
    function askMem() { if (eaters.running || Date.now() - memAt < 4000) return; memAt = Date.now(); eaters.running = true }
    Process { id: eaters; command: ["python3", Quickshell.shellPath("scripts/mem.py")]; stdout: StdioCollector { onStreamFinished: try { x.mem = JSON.parse(text) } catch (e) {} } }

    // ── вода: щодня з нуля ──
    property string waterDay: ""
    property int waterRaw: 0
    readonly property string today: Qt.formatDate(s.now, "yyyy-MM-dd")
    readonly property int water: waterDay === today ? waterRaw : 0
    function drink(n) { const v = Math.max(0, Math.min(20, water + n)); waterDay = today; waterRaw = v; store.setText(JSON.stringify({ day: today, n: v })) }
    FileView { id: store; path: Quickshell.statePath("water.json"); blockLoading: true; printErrors: false; onLoaded: try { const d = JSON.parse(text()); x.waterDay = d.day; x.waterRaw = d.n } catch (e) {} }

    // ── час у містах: зсув від UTC у хвилинах, раз на годину через перехід на літній час ──
    readonly property var places: [[L.t("Київ"), "Europe/Kyiv"], [L.t("Лондон"), "Europe/London"], [L.t("Нью-Йорк"), "America/New_York"], [L.t("Токіо"), "Asia/Tokyo"]]
    property var offsets: []
    property bool asked: false
    function askZones() { if (!asked) { asked = true; zones.running = true } }
    Timer { interval: 3600000; repeat: true; running: x.asked; onTriggered: zones.running = true }
    Process {
        id: zones
        command: ["sh", "-c", 'for z; do TZ="$z" date +%z; done', "sh"].concat(x.places.map(p => p[1]))
        stdout: StdioCollector { onStreamFinished: x.offsets = text.trim().split("\n").map(t => (t[0] === "-" ? -1 : 1) * (Number(t.slice(1, 3)) * 60 + Number(t.slice(3, 5)))) }
    }
}
