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
        if (live && visible && step > 0 && !Load.heavy && !Screens.hidden) slide.restart()
        else { slide.stop(); strip.x = -step }
    }
    onRevisionChanged: roll()
    onLiveChanged: roll()
    onVisibleChanged: roll()
    onStepChanged: roll()
    Item {
        id: strip
        width: c.width + c.step; height: c.height
        // трохи довше за крок, щоб не спинятись, поки йде наступний замір
        NumberAnimation on x { id: slide; running: false; from: 0; to: -c.step; duration: c.period * 1.05 }
    }
}
