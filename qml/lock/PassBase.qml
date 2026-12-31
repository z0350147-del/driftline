import QtQuick

// спільне для всіх версій введеного пароля: скільки символів, де стоять, що відбувається.
// Вигляд ніколи не залежить від самих символів, лише від їхнього місця
Item {
    id: w
    property int length: 0
    property color a
    property color b
    property bool busy: false       // перевіряємо
    property bool bad: false        // не той пароль
    property bool good: false       // вітаю назад
    property bool blind: false      // пароль показано текстом
    property real pitch: 28         // крок, поки символів небагато
    property bool caret: true
    readonly property color ok: "#6ee7a8"
    readonly property color no: "#ff5a6a"
    // після перевірки поле вже порожнє, а показ ще не скінчився
    property int held: 0
    signal hit(bool more)
    onLengthChanged: { const was = held; if (length === 0) seen = 0; if (length > 0) { held = length; hit(length > was || was === 0) } }
    onGoodChanged: if (!good) held = 0
    readonly property int count: Math.min(good ? held : length, 32)
    readonly property int lay: count || Math.min(held, 32)
    readonly property real step: Math.min(pitch, (width - 16) / Math.max(1, lay))
    readonly property real start: (width - lay * step) / 2
    // ряд їде цілим: якби кожен символ рухався сам, при швидкому наборі вони налазили б один на одного
    property real glide: start
    property int seen: 0            // скільки вже стояло: перший символ не їде, а просто з'являється
    onStartChanged: { slide.stop(); const was = seen; seen = count; if (was > 0 && count > 0) { slide.to = start; slide.start() } else glide = start }
    NumberAnimation { id: slide; target: w; property: "glide"; duration: 160; easing.type: Easing.OutCubic }
    readonly property real end: count ? glide + count * step + 4 : width / 2 - 48
    property real rush: 0           // біжить, поки перевіряємо
    NumberAnimation on rush { running: w.visible && w.busy; from: 0; to: Math.PI * 2; duration: 760; loops: Animation.Infinite }
    property real hot: busy ? 1 : 0; Behavior on hot { NumberAnimation { duration: 260 } }
    property real melt: good ? 1 : 0; Behavior on melt { NumberAnimation { duration: 380; easing.type: Easing.InOutCubic } }
    function blend(i) { const k = count > 1 ? Math.min(1, i / (count - 1)) : 0; return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
    function ink(i) { return good ? ok : bad ? no : blend(i) }
    function hop(i) { return hot * Math.pow(Math.max(0, Math.sin(rush - i * 0.6)), 2) }
}
