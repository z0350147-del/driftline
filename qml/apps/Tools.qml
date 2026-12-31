import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.qml.core

// запис екрана і яскравість монітора; знімки живуть у Capture.qml
Scope {
    id: t
    property var cfg
    signal told(string icon, string text, string right)
    signal capture(bool video, string quick)    // відкрити вікно знімка
    signal wholeScreen()
    signal pickColor()                          // піпетка
    signal recorded(string file)
    readonly property string runDir: Quickshell.env("XDG_RUNTIME_DIR")

    // ── запис: живе окремо від оболонки, тому її перезапуск його не обриває ──
    readonly property string recFile: runDir + "/driftline-rec"
    property real since: 0          // коли почався, мс; 0: не пишемо
    property real tick: Date.now()
    readonly property bool recording: since > 0
    readonly property int recSec: recording ? Math.max(0, Math.round((tick - since) / 1000)) : 0

    // region: "ШxВ+x+y" або порожньо для всього екрана
    function record(region, output) {
        if (recording || starter.running) return
        const sound = [cfg.recSound ? "default_output" : "", cfg.recMic ? "default_input" : ""].filter(x => x).join("|")
        starter.command = ["sh", "-c", `
            sleep 0.5; out=$1 fps=$2 sound=$3 where=$4 screen=$5
            if [ -n "$where" ]; then set -- -w region -region "$where"; else set -- -w "$screen"; fi
            [ -n "$sound" ] && set -- "$@" -a "$sound"
            d=$6/Records; mkdir -p "$d"; f=$d/$(date +%F_%H-%M-%S).mp4
            setsid gpu-screen-recorder "$@" -f "$fps" -o "$f" >/dev/null 2>&1 &
            p=$!; echo "$p $(date +%s) $f" > "$out"; sleep 1.2
            kill -0 $p 2>/dev/null && echo ok || { rm -f "$out"; echo fail; }`,
            "sh", recFile, String(cfg.recFps), sound, region, output || (Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name), Dirs.videos]
        starter.running = true
    }
    function stop() { if (recording && !stopper.running) stopper.running = true }
    function toggle() { if (recording) stop(); else record("", "") }
    Process {
        id: starter
        stdout: StdioCollector { onStreamFinished: { if (text.trim() === "fail") t.told("rec", L.t("Запис не почався"), "✕"); watch.running = true } }
    }
    Process {
        id: stopper
        command: ["sh", "-c", `read -r p s f < "$1" || exit
            grep -qx gpu-screen-reco "/proc/$p/comm" 2>/dev/null && kill -INT "$p"
            for i in $(seq 100); do kill -0 "$p" 2>/dev/null || break; sleep 0.1; done
            rm -f "$1"
            [ -s "$f" ] && echo "$f"`, "sh", t.recFile]
        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) t.recorded(f); else t.told("rec", L.t("Запис не зберігся"), "✕") } }
        onExited: watch.running = true
    }
    Process {
        id: watch
        running: true
        command: ["sh", "-c", 'read -r p s f < "$1" && grep -qx gpu-screen-reco "/proc/$p/comm" && echo "$s"', "sh", t.recFile]
        stdout: StdioCollector { onStreamFinished: { t.since = Number(text.trim()) * 1000; t.tick = Date.now() } }
    }
    Timer { interval: 1000; repeat: true; running: t.recording; onTriggered: { t.tick = Date.now(); if (t.recSec % 5 === 0 && !stopper.running) watch.running = true } }

    // ── яскравість: екран ноутбука (light.sh) або монітор через DDC; -1: не вміє ──
    readonly property string light: Quickshell.shellPath("scripts/light.sh")
    property string lamp: ""       // назва підсвітки ноутбука
    property real brightness: -1
    property int most: 100
    property int sent: -1
    // glide: те, що зараз іде в залізо. Підсвітка ноутбука пише швидко, тож веземо її плавно;
    // монітору по DDC потрібні сотні мілісекунд на команду, йому віддаємо одразу кінцеве
    property real glide: -1
    Behavior on glide { id: soften; enabled: t.lamp !== ""; SmoothedAnimation { id: slide; duration: 120; velocity: -1 } }
    onGlideChanged: push()
    function setBrightness(v) {
        if (brightness < 0) return
        if (lamp && !slide.running) { soften.enabled = false; glide = sent / most; soften.enabled = Qt.binding(() => t.lamp !== "") }
        brightness = Math.max(lamp ? 0.01 : 0, Math.min(1, v))   // ноутбук на нулі гасне зовсім
        glide = brightness
    }
    function push() {
        const n = Math.max(lamp ? 1 : 0, Math.round(glide * most))
        if (glide < 0 || setter.running || n === sent) return
        sent = n
        setter.command = lamp ? ["bash", light, "set", lamp, String(n)] : ["ddcutil", "setvcp", "10", String(n), "--noverify"]
        setter.running = true
    }
    Process { id: setter; onExited: t.push() }
    // яскравість ноутбука міняють і повз нас: звіряємось, коли відкривають меню
    function reread() { if (lamp && !setter.running && !slide.running) probe.running = true }
    Process {
        id: probe
        running: true
        command: ["sh", "-c", 'bash "$1" get || exec ddcutil getvcp 10 --terse', "sh", t.light]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/)
                if (p[0] !== "VCP" || !(Number(p[4]) > 0)) return
                t.lamp = p[5] ?? ""; t.most = Number(p[4]); t.sent = Number(p[3]); t.brightness = t.sent / t.most
            }
        }
    }

    IpcHandler {
        target: "tools"
        function record(): void { t.toggle() }
        function recordArea(): void { if (t.recording) t.stop(); else t.capture(true, "") }
        function video(): void { if (t.recording) t.stop(); else t.capture(true, "") }
        function ocr(): void { t.capture(false, "text") }
        function shot(): void { t.capture(false, "") }
        function color(): void { t.pickColor() }
        function shotFull(): void { t.wholeScreen() }
        function brightness(percent: int): void { t.setBrightness(percent / 100) }
        function brighter(step: int): void { t.setBrightness(t.brightness + step / 100); if (t.brightness >= 0) t.told("sun", L.t("Яскравість"), Math.round(t.brightness * 100) + "%") }
    }
}
