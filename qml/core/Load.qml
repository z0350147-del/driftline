pragma Singleton
import Quickshell
import QtQuick

// скільки рухається панель. Рівень обирає людина: low (мало й коротко), mid (звично), high (усе й на кожному кадрі).
// Крім того, на mid панель сама помічає, що комп'ютеру важко (рендер, збірка), і рухи, що грають самі собою, завмирають.
// Одного стрибка мало: треба 3 заміри поспіль, а щоб відпустити, хай буде спокійно теж 3 поспіль
Singleton {
    id: l
    property string level: "mid"
    readonly property bool low: level === "low"
    readonly property bool high: level === "high"
    // у скільки разів коротші рухи й чи відскакують вони
    readonly property real k: Game.plain ? 0 : low ? 0.5 : 1
    readonly property int back: low ? Easing.OutCubic : Easing.OutBack
    property bool on: true
    property real at: 0.75          // від якого навантаження процесора вже важко
    property bool busy: false
    readonly property bool tight: busy || Game.still    // справді важко
    readonly property bool heavy: low || tight          // рухам, що грають самі собою, стояти
    property int run: 0
    onOnChanged: { busy = false; run = 0 }
    function feed(cpu, gpu) {
        if (!on) return
        const turn = busy ? cpu < at - 0.25 && gpu < at - 0.15 : cpu > at || gpu > Math.min(0.97, at + 0.1)
        run = turn ? run + 1 : 0
        if (run >= 3) { busy = !busy; run = 0 }
    }
}
