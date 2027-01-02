import QtQuick

// підписка на спільний такт (Beat): rate "fine", "fast", "slow" або порожньо, коли рухатись не треба
QtObject {
    id: p
    property string rate: ""
    property string had: ""
    readonly property int every: rate === "fine" ? 1 : rate === "fast" ? 2 : 4
    signal step(real ms)
    function join(r) { if (r === had) return; if (had) Beat[had]--; had = r; if (r) Beat[r]++ }
    onRateChanged: join(rate)
    Component.onCompleted: join(rate)
    Component.onDestruction: join("")
    property Connections link: Connections { target: Beat; enabled: p.rate !== ""; function onTick(n) { if (n % p.every === 0) p.step(40 * p.every) } function onFrame(ms) { p.step(ms) } }
}
