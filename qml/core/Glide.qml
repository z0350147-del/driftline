import QtQuick

// доводить число до нового значення за чверть секунди на спільному такті. Для того, що міняється раз на секунду:
// перемальовується лише своє вікно, а не всі (див. Beat)
Pace {
    id: g
    property real value: 0
    property real to: 0
    property int steps: 7          // по 40 мс
    property real left: 0
    property bool soft: false      // швидко рушає й мʼяко спиняється
    rate: left > 0 ? "fine" : ""
    function go(v) { to = v; left = steps }
    function put(v) { left = 0; to = v; value = v }
    onStep: ms => {
        if (left <= 0) return
        const n = ms / 40
        value = left <= n ? to : value + (to - value) * (soft ? 1 - Math.pow(0.55, n) : n / left)
        left = Math.max(0, left - n)
    }
}
