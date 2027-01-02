import QtQuick

// доводить число до нового значення за чверть секунди на спільному такті. Для того, що міняється раз на секунду:
// перемальовується лише своє вікно, а не всі (див. Beat)
Pace {
    id: g
    property real value: 0
    property real to: 0
    property int steps: 7
    property int left: 0
    property bool soft: false      // швидко рушає й мʼяко спиняється
    rate: left > 0 ? "fine" : ""
    function go(v) { to = v; left = steps }
    function put(v) { left = 0; to = v; value = v }
    onStep: {
        if (left < 1) return
        value = left === 1 ? to : value + (to - value) * (soft ? 0.45 : 1 / left)
        left--
    }
}
