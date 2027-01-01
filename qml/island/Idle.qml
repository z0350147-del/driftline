import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: idle
    property var cfg
    signal lockRequested()
    // сон (кришка ноутбука, кнопка, таймер): просимо систему зачекати, замикаємо, тоді відпускаємо.
    // Екран замка має встигнути намалюватись, тому відпускаємо за півтори секунди
    Process {
        id: nap
        running: idle.cfg.lockSleep === true
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=sleep", "--mode=delay", "--who=Driftline", "--why=Lock the screen", "setpriv", "--pdeathsig", "TERM", "bash", "-c",
            "exec 3< <(exec setpriv --pdeathsig TERM gdbus monitor --system --dest org.freedesktop.login1 --object-path /org/freedesktop/login1); while read -r l <&3; do case $l in *'PrepareForSleep (true'*) echo sleep; sleep 1.5; exit;; esac; done"]
        stdout: SplitParser { onRead: idle.lockRequested() }
        onExited: if (idle.cfg.lockSleep) again.restart()
    }
    Timer { id: again; interval: 8000; onTriggered: nap.running = idle.cfg.lockSleep === true }
    // 0 хвилин = вимкнено
    IdleMonitor {
        enabled: idle.cfg.lockMin > 0; timeout: idle.cfg.lockMin * 60
        onIsIdleChanged: if (isIdle) idle.lockRequested()
    }
    IdleMonitor {
        enabled: idle.cfg.screenMin > 0; timeout: idle.cfg.screenMin * 60
        onIsIdleChanged: Quickshell.execDetached(["wlopm", isIdle ? "--off" : "--on", "*"])
    }
    IdleMonitor {
        enabled: idle.cfg.sleepMin > 0; timeout: idle.cfg.sleepMin * 60
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/sys.sh"), "suspend"])
    }
}
