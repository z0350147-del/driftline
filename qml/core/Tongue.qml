pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// якою мовою людина говорить: вибрана, інакше мова панелі. Панель англійською, а розкладка є й рідна: тоді рідна
Singleton {
    id: t
    property string guess: "en"
    function of(cfg) { return cfg.voiceLang && cfg.voiceLang !== "auto" ? cfg.voiceLang : cfg.lang && cfg.lang !== "en" ? cfg.lang : guess }
    function sure(cfg) { return !!cfg.voiceLang && cfg.voiceLang !== "auto" }
    Process { running: true; command: ["python3", "-B", Quickshell.shellPath("scripts/tongue.py")]; stdout: StdioCollector { onStreamFinished: if (text.trim()) t.guess = text.trim() } }
}
