import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.qml.core

// тема зі шпалери: які кольори на ній є, який із них головний і наскільки він яскравий
ClippingRectangle {
    id: w
    property var cfg
    property bool shown: false
    signal taken()              // увімкнути
    signal tuned(var what)      // pick, style або mode
    readonly property bool on: cfg.matugen === true
    property var found: []
    property string pick: ""
    readonly property string style: cfg.matugenStyle || "vivid"
    readonly property bool lit: cfg.matugenMode === "light"
    width: 808; height: 148; radius: 24; color: cfg.background

    // перераховуємо, коли змінилось те, від чого залежать кружечки
    readonly property string about: shown && cfg.wallpaper ? [cfg.wallpaper, style, cfg.matugenMode, cfg.matugenPick, cfg.matugenFor].join("\n") : ""
    onAboutChanged: if (about) soon.restart()
    Component.onCompleted: if (about) soon.restart()
    Timer { id: soon; interval: 350; onTriggered: if (look.running) restart(); else look.running = true }
    Process {
        id: look
        command: ["python3", Quickshell.shellPath("scripts/palette.py"), "show"]
        stdout: StdioCollector { onStreamFinished: {
            let r = null
            try { r = JSON.parse(text) } catch (e) {}
            if (!r || r.wall !== w.cfg.wallpaper) { if (!r) w.found = []; return }
            w.found = r.colors; w.pick = r.pick
        } }
    }

    Image {
        anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900
        source: w.shown && w.cfg.wallpaper ? "file://" + w.cfg.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
        scale: mm.containsMouse ? 1.05 : 1
        Behavior on scale { NumberAnimation { duration: 600 * Load.k; easing.type: Easing.OutCubic } }
    }
    Rectangle { anchors.fill: parent; color: "#a6000000" }
    MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); w.taken() } }

    T { x: 22; y: 34; text: "Matugen"; color: "#ffffff"; font { pixelSize: 24; bold: true } }
    T { x: 22; y: 72; width: 290; wrapMode: Text.WordWrap; color: "#ddffffff"; text: w.on ? L.t("Клацни колір, щоб зробити його головним") : L.t("Клацни, щоб узяти кольори зі шпалери") }

    Row {
        anchors { right: parent.right; rightMargin: 22 } y: 24; spacing: 8
        Repeater {
            model: w.found
            Item {
                id: dot
                required property var modelData
                required property int index
                readonly property bool current: w.on && w.pick === modelData.from
                width: 44; height: 44
                transform: Appear { from: 12; delay: dot.index * 35 }
                Rectangle { anchors.centerIn: parent; width: 44; height: 44; radius: 22; color: "transparent"; border { width: 2; color: "#ffffff" } opacity: dot.current ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 * Load.k } } }
                Rectangle {
                    property real side: dot.current ? 34 : pm.containsMouse ? 42 : 38
                    anchors.centerIn: parent; width: side; height: side; radius: side / 2; color: "#" + dot.modelData.accent
                    Behavior on side { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
                    Behavior on color { ColorAnimation { duration: 250 * Load.k } }
                }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); w.pick = dot.modelData.from; w.tuned({ pick: dot.modelData.from, accent: dot.modelData.accent }) } }
            }
        }
    }
    Row {
        anchors { right: parent.right; rightMargin: 22 } y: 88; spacing: 6
        Repeater {
            model: [["vivid", L.t("Соковиті")], ["soft", L.t("М’які")], ["photo", L.t("Як на фото")], ["mono", L.t("Сірі")]]
            Rectangle {
                id: st
                required property var modelData
                readonly property bool current: w.on && w.style === modelData[0]
                width: name.implicitWidth + 28; height: 34; radius: 17
                color: current ? "#ffffff" : sm.containsMouse ? "#4dffffff" : "#29ffffff"
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                T { id: name; anchors.centerIn: parent; text: st.modelData[1]; color: st.current ? "#141414" : "#ffffff"; font { pixelSize: 13; bold: st.current } }
                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); w.tuned({ style: st.modelData[0] }) } }
            }
        }
        // з темою за часом доби світле й темне міняє вона
        Rectangle {
            visible: !w.cfg.autoTheme
            width: 34; height: 34; radius: 17; color: lm.containsMouse ? "#4dffffff" : "#29ffffff"
            Behavior on color { ColorAnimation { duration: 160 * Load.k } }
            Icon { anchors.centerIn: parent; width: 18; height: 18; name: w.lit ? "sun" : "moon"; tint: "#ffffff" }
            MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); w.tuned({ mode: w.lit ? "dark" : "light" }) } }
        }
    }
    Rectangle { anchors.fill: parent; radius: 24; color: "transparent"; border { width: w.on ? 3 : 0; color: w.cfg.color1 } }
}
