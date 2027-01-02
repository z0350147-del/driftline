pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// звуки панелі. Відкриття й закриття в одну мить (одне меню замість іншого) звучать як одне відкриття
Singleton {
    id: x
    property var cfg
    property bool ready: false          // під час запуску мовчимо
    property string next: ""
    function play(n) { if (cfg?.uiSounds && ready && !(Game.on && cfg?.gameSounds)) now(n) }
    // вибір опції: якщо від нього щось відкрилось чи закрилось, чути лише те
    function pick() { if (next === "") next = "tick"; soon.restart() }
    // повзунок: крапля на кожні 5%, що вище значення, то вищий тон
    property int notch: -1
    property real slid: 0
    function slide(v, fresh) {
        const k = Math.round(Math.max(0, Math.min(1, v)) * 20), t = Date.now()
        if (!fresh && (k === notch || t - slid < 45)) return
        notch = k; slid = t; play("n" + Math.round(k / 2))
    }
    // набір тексту в полях панелі
    property int last: 0
    property real typed: 0
    function key(del) {
        const t = Date.now()
        if (!cfg?.uiKeys || t - typed < 28) return
        typed = t; last = (last + 1 + Math.floor(Math.random() * 3)) % 4
        play(del ? "keydel" : "key" + (last + 1))
    }
    // панель може перезапуститись сама (зник монітор, впала): вдруге за сеанс вітання не грає
    // вітання довге, тому його тримаємо й глушимо, коли пропустили
    Process { id: hello; command: ["sh", "-c", "m=\"$XDG_RUNTIME_DIR/driftline-greeted-${HYPRLAND_INSTANCE_SIGNATURE:-$WAYLAND_DISPLAY}\"; [ -e \"$m\" ] && exit; : > \"$m\"; exec pw-play --volume \"$1\" \"$2\"", "hi",
        String(x.cfg?.uiVolume ?? 0.4), Quickshell.shellPath("assets/sounds/welcome.ogg")] }
    function greet(on) { hello.running = on && x.cfg?.uiSounds === true }
    // затиснули й тримають: звук м'яко росте, відпустили, і він тихне
    Process { id: hum; command: ["pw-play", "--volume", String(x.cfg?.uiVolume ?? 0.4), Quickshell.shellPath("assets/sounds/hold-" + (x.cfg?.holdSound || "rise") + ".wav")] }
    function hold(on) { hum.running = on && ready && !(Game.on && x.cfg?.gameSounds) && x.cfg?.uiSounds === true && x.cfg?.holdSound !== "off" }
    function now(n) { Quickshell.execDetached(["pw-play", "--volume", String(cfg?.uiVolume ?? 0.4), Quickshell.shellPath("assets/sounds/" + n + ".wav")]) }
    function panel(open) { if (open) next = "open"; else if (next !== "open") next = "close"; soon.restart() }
    Timer { id: soon; interval: 25; onTriggered: { x.play(x.next); x.next = "" } }
}
