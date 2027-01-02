import QtQuick
import qs.qml.core

// циферблат iOS: світлий удень, темний уночі
Item {
    id: f
    property var kit                // віджет із кольорами
    property real hour: 0
    property real minute: 0
    property real second: -1        // менше нуля: без секундної стрілки
    property bool night: false
    property bool numbers: true
    readonly property real r: width / 2
    readonly property color plate: kit.glass ? night ? "#26ffffff" : "#47ffffff" : kit.real ? night ? "#3a3a3c" : "#ffffff" : night ? kit.soft(0.14) : kit.accent
    readonly property color mark: kit.glass ? "#ffffff" : kit.real ? night ? "#ffffff" : "#000000" : night ? kit.ink : Theme.bg
    component Hand: Item {
        property real turn
        property real len
        property real w
        property real tail: 0
        property color color: f.mark
        anchors.centerIn: parent; rotation: move.value
        // найкоротшим шляхом: з 59-ї секунди на нульову вперед, а не назад через пів кола
        function aim() {
            const now = move.value % 360, d = ((turn - now) % 360 + 540) % 360 - 180
            if (f.kit.live && f.kit.visible && visible && !Screens.hidden) { move.value = now; move.go(now + d) } else move.put(turn)
        }
        onTurnChanged: aim()
        Component.onCompleted: move.put(turn)
        Glide { id: move; soft: true }
        Rectangle { x: -parent.w / 2; y: -parent.len; width: parent.w; height: parent.len + parent.tail; radius: width / 2; color: parent.color; antialiasing: true }
    }
    Rectangle { anchors.fill: parent; radius: f.r; color: f.plate; antialiasing: true; border { width: f.kit.real && !f.night && Theme.light ? 1 : 0; color: "#1f000000" } }
    Repeater { model: f.numbers ? 12 : 0
        Text { required property int index
            readonly property real a: (index + 1) * Math.PI / 6
            x: f.r + Math.sin(a) * f.r * 0.79 - width / 2; y: f.r - Math.cos(a) * f.r * 0.79 - height / 2
            text: index + 1; color: f.mark; font { pixelSize: Math.max(8, Math.round(f.r * 0.2)); weight: 600 } } }
    Hand { turn: (f.hour % 12 + f.minute / 60) * 30; len: f.r * 0.5; w: Math.max(2.5, f.r * 0.07); tail: f.r * 0.05 }
    Hand { turn: f.minute * 6; len: f.r * 0.78; w: Math.max(2, f.r * 0.055); tail: f.r * 0.05 }
    Hand { visible: f.second >= 0; turn: f.second * 6; len: f.r * 0.84; w: 1.5; tail: f.r * 0.18; color: f.kit.real ? "#ff9f0a" : f.mark }
    Rectangle { anchors.centerIn: parent; width: Math.max(4, f.r * 0.11); height: width; radius: width / 2; color: f.second >= 0 && f.kit.real ? "#ff9f0a" : f.mark }
}
