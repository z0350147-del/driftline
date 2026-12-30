import Quickshell
import Quickshell.Wayland
import QtQuick

Scope {
    id: idle
    property var cfg
    signal lockRequested()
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
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
    }
}
