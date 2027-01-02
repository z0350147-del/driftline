import QtQuick
import qs.qml.core

// стрічка графіка: з кожним заміром плавно від'їжджає на один крок ліворуч, новий заїжджає справа
Item {
    id: c
    default property alias content: strip.data
    property real step: 0
    property int revision: 0
    property int period: 250
    property bool live: true
    function roll() {
        if (live && visible && step > 0 && !Load.heavy && !Screens.hidden) { strip.x = 0; slide.since = Date.now(); slide.on = true }
        else { slide.on = false; strip.x = -step }
    }
    onRevisionChanged: roll()
    onLiveChanged: roll()
    onVisibleChanged: roll()
    onStepChanged: roll()
    // крок за секунду лише кілька пікселів, тож рухаємо по чверті пікселя, а не на кожному кадрі:
    // Animation тут змушувала б малювати всі вікна панелі 60 разів на секунду
    Pace {
        id: slide
        property bool on: false
        property real since: 0
        rate: !on ? "" : c.step * 1000 / c.period > 4 ? "fine" : "fast"
        onStep: {
            // трохи довше за крок, щоб не спинятись, поки йде наступний замір
            const k = Math.min(1, (Date.now() - since) / (c.period * 1.05))
            strip.x = -c.step * k
            if (k >= 1) on = false
        }
    }
    Item {
        id: strip
        width: c.width + c.step; height: c.height
    }
}
