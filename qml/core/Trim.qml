import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// дрібниці поза панеллю: курсор і вигляд термінала. Роблять cursor.sh і term.sh
Scope {
    id: t
    property var cfg
    property bool ready: false
    property bool live: false       // початковий стан уже звірено: далі слухаємо людину
    signal undo()
    signal cursorUndo(string id)
    readonly property string look_: cfg.cursorLook + cfg.cursorSize
    readonly property string hide_: cfg.cursorHide + "|" + cfg.cursorTyping
    readonly property bool term: cfg.driftTerm
    onReadyChanged: if (ready && !live) look.running = true
    Component.onCompleted: if (ready) look.running = true
    onLook_Changed: if (live) hand()
    onHide_Changed: if (live) Cursors.hide(cfg.cursorHide, cfg.cursorTyping)
    onTermChanged: if (live) { act.command = ["bash", Quickshell.shellPath("scripts/term.sh"), term ? "on" : "off"]; act.running = true }
    function hand() { if (cfg.cursorLook !== Cursors.worn || cfg.cursorLook !== "system") Cursors.wear(cfg.cursorLook, cfg.cursorSize) }
    function rules() { if (cfg.cursorHide > 0 || cfg.cursorTyping) Cursors.hide(cfg.cursorHide, cfg.cursorTyping) }
    Connections { target: Cursors; function onUndo(id) { t.cursorUndo(id) } }
    // після перечитування конфіга Hyprland забуває, коли ховати курсор
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "configreloaded") t.rules() } }
    // термінал міг увімкнути установник, а вимкнути сама людина: правда у файлах
    Process {
        id: look
        command: ["bash", Quickshell.shellPath("scripts/term.sh"), "status"]
        stdout: StdioCollector { onStreamFinished: { const on = text.trim() === "on"; if (t.cfg.driftTerm !== on) t.cfg.driftTerm = on; t.hand(); t.rules(); Qt.callLater(() => t.live = true) } }
    }
    Process {
        id: act
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.trim()
                if (!m) return
                t.undo()
                Quickshell.execDetached(["notify-send", "-a", "Driftline", L.t("Термінал не змінено"), m.startsWith("missing:") ? L.t("Спершу встанови: ") + "sudo pacman -S" + m.slice(8) : m])
            }
        }
    }
}
