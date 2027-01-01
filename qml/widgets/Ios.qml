import QtQuick
import qs.qml.core

// спільне для віджетів у стилі iOS: картка, чорнило й кольори.
// paint: ios (як на айфоні), theme (відтінки акценту), glass (прозорі, під ними розмита шпалера)
Item {
    id: i
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    property var tint: null         // [верх, низ]: кольорова картка, як у погоди. Діє лише в кольорах iOS
    readonly property string paint: d?.paint ?? "ios"
    property bool clear: false      // завжди скляна, хіба що колір узято з теми
    readonly property bool real: paint === "ios" && !clear
    readonly property bool glass: paint === "glass" || paint === "ios" && clear
    readonly property bool dyed: real && !!tint
    readonly property color accent: cfg.color1
    readonly property color card: glass ? "#47101014" : real ? Theme.alt("#1c1c1e", "#ffffff") : Qt.tint(Theme.bg, Qt.alpha(accent, 0.14))
    readonly property color ink: glass || dyed ? "#ffffff" : real ? Theme.alt("#ffffff", "#000000") : Theme.text
    readonly property int round: 40
    default property alias content: body.data
    function soft(a) { return Qt.alpha(ink, a) }
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property var hues: ({ red: ["#ff453a", 0], orange: ["#ff9f0a", 0.06], yellow: ["#ffd60a", 0.1], green: ["#30d158", -0.1], cyan: ["#64d2ff", 0.12], blue: ["#0a84ff", -0.05], pink: ["#ff375f", 0.03] })
    function tone(n) {
        if (glass) return "#ffffff"
        if (real) return hues[n][0]
        return Qt.hsla(Math.max(0, accent.hslHue), accent.hslSaturation, Math.max(0.25, Math.min(0.92, accent.hslLightness + hues[n][1])), 1)
    }
    Rectangle {
        anchors.fill: parent; radius: i.round; antialiasing: true
        gradient: Gradient { GradientStop { position: 0; color: i.dyed ? i.tint[0] : i.card } GradientStop { position: 1; color: i.dyed ? i.tint[1] : i.card } }
        border { width: 1; color: i.glass ? "#40ffffff" : i.dyed ? "#1fffffff" : i.soft(0.08) }
    }
    Item { id: body; anchors.fill: parent }
}
