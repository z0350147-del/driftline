import Quickshell
import Quickshell.WindowManager
import QtQuick

// столи через ext-workspace-v1: labwc, Wayfire та інші, з якими оболонка не говорить напряму
Scope {
    readonly property var list: Array.from(WindowManager.windowsets ?? []).filter(s => s.shouldDisplay !== false)
    function go(n) { list[n - 1]?.activate() }
}
