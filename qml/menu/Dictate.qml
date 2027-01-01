import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core
import qs.qml.ai

// диктування: слухає до паузи, віддає текст і слухає далі, поки не вимкнуть.
// Розпізнає цей комп'ютер; якщо в чаті вибрано Gemini, то разом із ним
Item {
    id: d
    property var cfg
    property string state2: ""       // listen, work
    readonly property bool on: state2 !== ""
    readonly property bool cloud: Ai.by === "gemini"
    property string bad: ""
    signal said(string text)
    readonly property string wav: Quickshell.env("XDG_RUNTIME_DIR") + "/driftline-note.wav"
    function flip() { if (on) stop(); else { bad = ""; listen() } }
    function listen() { state2 = "listen"; ear.running = true }
    // сказане до вимкнення теж дописуємо
    function stop() { if (state2 === "listen") { last = true; ear.signal(2) } else drop() }
    function drop() { if (on) rest.restart(); state2 = ""; last = false; ear.running = false }
    property bool last: false
    Process {
        id: ear
        command: ["python3", Quickshell.shellPath("scripts/listen.py"), d.wav]
        onExited: code => { if (d.state2 !== "listen") return; if (code === 0) { d.state2 = "work"; brain.ask() } else { if (code !== 2) d.bad = L.t("Мікрофон не відповідає"); d.drop() } }
    }
    // модель лишається завантаженою, поки диктують, і ще хвилину потому
    Process {
        id: brain
        running: d.on || rest.running
        stdinEnabled: true
        command: ["python3", "-B", Quickshell.shellPath("scripts/dictate.py")]
        function ask() { write(JSON.stringify({ wav: d.wav, by: Ai.by, lang: Tongue.of(d.cfg), sure: Tongue.sure(d.cfg) }) + "\n") }
        onExited: if (d.state2 === "work") { d.bad = L.t("Розпізнати не вийшло"); d.drop() }
        stdout: SplitParser { onRead: l => {
            if (d.state2 !== "work") return
            let r = {}; try { r = JSON.parse(l) } catch (e) {}
            const t = (r.t ?? "").replace(/\[[^\]]*\]|\([^)]*\)/g, "").replace(/\s+/g, " ").trim(), end = d.last
            if (r.none) { d.bad = L.t("Нема чим розпізнати: вибери Gemini в чаті зі ШІ або постав whisper"); d.drop(); return }
            if (t) d.said(t)
            if (end) d.drop(); else d.listen()
        } }
    }
    Timer { id: rest; interval: 60000 }
    Component.onDestruction: drop()
}
