import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.qml.core

// один віджет: рамка, розмір і потрібний вигляд. d: { type, look, k, bare, text }
Item {
    id: f
    property var cfg
    property var s
    property var h
    property var d
    property bool live: true
    property Item frost: null       // розмита шпалера з-під віджета (дає WidgetBoard)
    property point at: Qt.point(0, 0)
    readonly property bool glass: cfg.widgetSkin === "glass"
    readonly property bool wave: d?.type === "viz" && d?.look === "wave"
    property real k: d?.k ?? 1
    readonly property bool wants: inner.item?.keys === true && (inner.item.near || inner.item.typing)     // віджет, у який друкують
    readonly property var look: WidgetKit.look(d?.type, d?.look)
    readonly property bool own: look[5] === true       // малює себе сам, картка не потрібна
    readonly property bool ios: WidgetKit.ios(d?.type)
    readonly property bool misty: frost && (ios ? d?.paint === "glass" || d?.type === "iosMusic" && d?.paint !== "theme" : glass && !bare)
    readonly property bool bare: d?.bare === true || own
    readonly property string file: ({ clock: "Clock", analog: "Analog", calendar: "Calendar", year: "Year", sun: "Sun", player: "Player", viz: "Viz", lyrics: "Lyrics", cpu: "Meter", gpu: "Meter", ram: "Meter", disk: "Meter", temp: "Meter", net: "Net", uptime: "Uptime", weather: "Weather", wellbeing: "Well", power: "Power", agenda: "Agenda", note: "Note", user: "User", logo: "Logo",
        moon: "Moon", time: "Time", until: "Until", world: "World", focus: "Focus", volume: "Volume", toggles: "Toggles", spaces: "Spaces", battery: "Battery", system: "System", photo: "Photo", notifs: "Notifs", forecast: "Forecast", apps: "Apps", mem: "Mem", board: "Board", shape: "Shape", term: "Term", console: "Console" })[d?.type] ?? (ios ? "I" + d.type.slice(1) : "")
    // зміна вигляду: картка плавно міняє форму, старий вміст від'їжджає, новий приїжджає з іншого боку
    property int dir: 1
    property bool up: false
    property var seen: look
    readonly property string key: (d?.type ?? "") + "/" + (d?.look ?? "")
    property string was: ""
    property real bw: look[2]
    property real bh: look[3]
    property real round: look[4] ? 1 : 0
    readonly property bool smooth: up && visible && live
    Behavior on bw { enabled: f.smooth; NumberAnimation { duration: 460 * Load.k; easing.type: Easing.OutCubic } }
    Behavior on bh { enabled: f.smooth; NumberAnimation { duration: 460 * Load.k; easing.type: Easing.OutCubic } }
    Behavior on round { enabled: f.smooth; NumberAnimation { duration: 460 * Load.k; easing.type: Easing.OutCubic } }
    Component.onCompleted: { seen = look; was = d?.type ?? ""; up = true }
    onKeyChanged: {
        if (!up) return
        if (smooth && was === d?.type) turn.restart(); else { turn.stop(); seen = look; inner.slide = 0; inner.pop = 1; inner.opacity = 1 }
        was = d?.type ?? ""
    }
    SequentialAnimation {
        id: turn
        ParallelAnimation {
            NumberAnimation { target: inner; property: "opacity"; to: 0; duration: 150 }
            NumberAnimation { target: inner; property: "slide"; to: -60 * f.dir; duration: 170; easing.type: Easing.InCubic }
            NumberAnimation { target: inner; property: "pop"; to: 0.9; duration: 170; easing.type: Easing.InCubic }
        }
        ScriptAction { script: { f.seen = f.look; inner.slide = 70 * f.dir } }
        ParallelAnimation {
            NumberAnimation { target: inner; property: "opacity"; to: 1; duration: 260 }
            NumberAnimation { target: inner; property: "slide"; to: 0; duration: 440; easing.type: Load.back; easing.overshoot: 1.2 }
            NumberAnimation { target: inner; property: "pop"; to: 1; duration: 440; easing.type: Load.back; easing.overshoot: 1.2 }
        }
    }
    width: bw * k; height: bh * k
    // скло: шматок розмитої шпалери саме з цього місця
    ClippingRectangle {
        anchors.fill: parent; radius: plate.radius; color: "transparent"; opacity: f.ios ? 1 : plate.opacity; visible: f.misty
        ShaderEffectSource { anchors.fill: parent; smooth: true; sourceItem: f.misty ? f.frost : null
            readonly property real z_: f.frost?.shrink ?? 1
            sourceRect: Qt.rect(f.at.x / z_, f.at.y / z_, f.width / z_, f.height / z_) }
    }
    Rectangle {
        id: plate
        anchors.fill: parent; visible: opacity > 0; opacity: f.bare ? 0 : 1
        Behavior on opacity { enabled: f.smooth; NumberAnimation { duration: 260 * Load.k } }
        readonly property real plain: f.ios ? 40 * f.k : Math.max(20, Math.min(32, f.cfg.cardRadius)) * f.k
        radius: plain + (Math.min(width, height) / 2 - plain) * f.round
        color: f.glass ? Qt.alpha(f.cfg.background, Math.min(1, (f.cfg.widgetFill ?? 0.5) + (f.frost ? 0 : 0.12))) : f.cfg.background; border { width: 1; color: Theme.fade(f.glass ? 0.2 : 0.1) }
    }
    Loader {
        id: inner
        property real slide: 0
        property real pop: 1
        width: f.seen[2]; height: f.seen[3]
        x: Math.round((f.width - width) / 2 + slide * f.k); y: Math.round((f.height - height) / 2); scale: f.k * pop
        // без фону текст лежить на шпалері, тінь тримає його читабельним
        layer.enabled: f.bare && !f.wave && !(f.own && f.d?.bare !== true)
        // картинку робимо одразу потрібного розміру: інакше збільшений віджет розмитий
        layer.textureSize: Qt.size(Math.ceil(width * Math.max(1, f.k) * Screen.devicePixelRatio), Math.ceil(height * Math.max(1, f.k) * Screen.devicePixelRatio))
        layer.smooth: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.6; shadowBlur: 0.7; shadowVerticalOffset: 2 }
        readonly property string want: f.file
        onWantChanged: load()
        Component.onCompleted: load()
        function load() { if (want) setSource("Wg" + want + ".qml", { cfg: f.cfg, s: f.s, h: f.h, d: f.d, look: f.seen[0], live: f.live }) }
        onLoaded: {
            item.cfg = Qt.binding(() => f.cfg); item.d = Qt.binding(() => f.d); item.look = Qt.binding(() => f.seen[0]); item.live = Qt.binding(() => f.live)
        }
        // новий вигляд з'являється м'яко
        NumberAnimation on opacity { from: 0; to: 1; duration: 350 }
    }
}
