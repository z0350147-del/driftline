pragma Singleton
import Quickshell
import Quickshell.Wayland
import QtQuick

// ігровий режим: помічає гру за її вікном. Поки вона перед очима, сповіщення чекають, а рухи завмирають.
// Коли саме вмикатись (gameWhen): game будь-яка гра, full гра на весь екран, any що завгодно на весь екран, hand лише вручну
Singleton {
    id: g
    property var cfg
    property bool on: false
    property alias hand: kept.hand  // людина ввімкнула сама: діє, доки не вимкне або не вийде із сеансу
    property int missed: 0          // скільки сповіщень прийшло за гру
    readonly property bool quiet: on && cfg?.gameQuiet === true
    readonly property bool still: on && cfg?.gameStill !== false && cfg?.gameDesk !== false
    readonly property bool mute: on && cfg?.gameStill !== false && cfg?.gameWave !== false     // музична хвиля
    readonly property bool plain: on && cfg?.gameLayers !== false      // меню зʼявляються одразу
    readonly property string bare: !on ? "" : [cfg?.gameWins !== false ? "win" : "", cfg?.gameSpaces !== false ? "spaces" : "",
        cfg?.gameLayers !== false ? "layers" : "", cfg?.gameBlur ? "soft" : ""].filter(x => x).join(" ")
    readonly property string when: cfg?.gameWhen ?? "game"
    signal left(int missed)
    readonly property var top: ToplevelManager.activeToplevel
    readonly property bool seen: cfg?.gameMode === true && (hand || when !== "hand" && (top ? fits(top) : on && ToplevelManager.toplevels.values.some(fits)))    // меню панелі забирає фокус, але гра триває
    // крамниці й запускачі теж записані як ігри
    readonly property var shops: /steam$|steamwebhelper|lutris|heroic|bottles|prismlauncher|multimc|itch$|minigalaxy|protonup|protontricks|retroarch-assets/
    function fits(t) { return when === "any" && t.fullscreen || plays(t) && (when !== "full" || t.fullscreen) }
    // те, що людина додала сама: за назвою вікна або ярлика
    function mine(app) { const l = cfg?.gameApps ?? []; return l.length > 0 && (l.indexOf(app.toLowerCase()) >= 0 || l.indexOf(String(DesktopEntries.heuristicLookup(app)?.id ?? "").toLowerCase()) >= 0) }
    function plays(t) {
        const id = String(t.appId ?? "").toLowerCase()
        if (!id) return false
        if (/^steam_app_[1-9]\d*$/.test(id) || id === "gamescope" || mine(t.appId)) return true
        if (!t.fullscreen || shops.test(id)) return false
        if (/\.exe$|\.x86_64$|^minecraft|^(cs2|dota2|hl2_linux|tf_linux64|osu!?|factorio|terraria.*|stardew.*|sober|org\.vinegarhq\.sober)$/.test(id)) return true
        return (DesktopEntries.heuristicLookup(t.appId)?.categories ?? []).indexOf("Game") >= 0
    }
    PersistentProperties { id: kept; reloadableId: "game"; property bool hand: false }
    // заставки й перемикання вікон миготять: вмикаємось і вимикаємось не одразу. Вручну чекати нема чого
    onSeenChanged: wait.restart()
    onWhenChanged: if (when !== "hand") hand = false
    readonly property bool armed: cfg?.gameMode === true
    onArmedChanged: if (!armed) hand = false
    onHandChanged: Qt.callLater(() => { wait.stop(); turn() })
    function turn() { if (on === seen) return; on = seen; if (on) missed = 0; else if (missed > 0) left(missed) }
    Timer { id: wait; interval: g.seen ? 1200 : 3000; onTriggered: g.turn() }
    onBareChanged: Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/game.sh")].concat(bare ? bare.split(" ") : []))
    // панель могла впасти посеред гри
    Component.onCompleted: Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/game.sh")])
}
