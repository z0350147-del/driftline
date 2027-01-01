pragma Singleton
import Quickshell
import Quickshell.Wayland
import QtQuick

// ігровий режим: помічає гру за її вікном. Поки вона перед очима, сповіщення чекають, а рухи завмирають
Singleton {
    id: g
    property var cfg
    property bool on: false
    property int missed: 0          // скільки сповіщень прийшло за гру
    readonly property bool quiet: on && cfg?.gameQuiet === true
    signal left(int missed)
    readonly property var top: ToplevelManager.activeToplevel
    readonly property bool seen: cfg?.gameMode === true && (top ? plays(top) : on && ToplevelManager.toplevels.values.some(plays))    // меню панелі забирає фокус, але гра триває
    // крамниці й запускачі теж записані як ігри
    readonly property var shops: /steam$|steamwebhelper|lutris|heroic|bottles|prismlauncher|multimc|itch$|minigalaxy|protonup|protontricks|retroarch-assets/
    function plays(t) {
        const id = String(t.appId ?? "").toLowerCase()
        if (!id) return false
        if (/^steam_app_[1-9]\d*$/.test(id) || id === "gamescope") return true
        if (!t.fullscreen || shops.test(id)) return false
        if (/\.exe$|\.x86_64$|^minecraft|^(cs2|dota2|hl2_linux|tf_linux64|osu!?|factorio|terraria.*|stardew.*|sober|org\.vinegarhq\.sober)$/.test(id)) return true
        return (DesktopEntries.heuristicLookup(t.appId)?.categories ?? []).indexOf("Game") >= 0
    }
    // заставки й перемикання вікон миготять: вмикаємось і вимикаємось не одразу
    onSeenChanged: wait.restart()
    Timer { id: wait; interval: g.seen ? 1200 : 3000; onTriggered: if (g.on !== g.seen) { g.on = g.seen; if (g.on) g.missed = 0; else if (g.missed > 0) g.left(g.missed) } }
    onOnChanged: Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/game.sh"), on ? "on" : "off"])
    // панель могла впасти посеред гри
    Component.onCompleted: Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/game.sh"), "off"])
}
