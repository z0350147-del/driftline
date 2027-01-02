import Quickshell.Widgets
import QtQuick
import qs.qml.core

// пункт керування: перемикачі, а в середньому ще музика й гучність
Ios {
    id: v
    readonly property var p: s.player
    readonly property real loud: s.muted ? 0 : Math.max(0, Math.min(1, s.volume))
    readonly property var acts: [["sun", s.night, "orange", () => v.s.night = !v.s.night], ["moon", s.dnd, "blue", () => v.s.dnd = !v.s.dnd],
        ["shot", false, "blue", () => v.s.tools.capture(false, "")], ["rec", s.tools.recording, "red", () => v.s.tools.toggle()]]
    Grid { x: 17; y: 17; columns: 2; spacing: 12
        Repeater { model: 4; Rectangle {
            id: k
            required property int index
            readonly property var m: v.acts[index]
            width: 62; height: 62; radius: 31; color: m[1] ? v.glass ? "#ffffff" : v.tone(m[2]) : v.soft(km.containsMouse ? 0.24 : 0.13); Behavior on color { ColorAnimation { duration: 180 * Load.k } }
            scale: km.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
            Icon { anchors.centerIn: parent; width: 25; height: 25; name: k.m[0]; tint: !k.m[1] ? v.ink : v.glass ? "#1c1c1e" : v.real ? "#ffffff" : Theme.bg }
            MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); k.m[3]() } } } } }
    Rectangle { visible: v.look === "medium"; x: 167; y: 17; width: 104; height: 136; radius: 28; color: v.soft(0.1)
        T { x: 10; y: 16; width: 84; horizontalAlignment: Text.AlignHCenter; maximumLineCount: 1; color: v.ink; text: Song.title(v.p) || L.t("Музика"); font { pixelSize: 12; weight: 700 } }
        T { x: 10; y: 34; width: 84; horizontalAlignment: Text.AlignHCenter; maximumLineCount: 1; color: v.soft(0.55); text: Song.artist(v.p) || (Song.title(v.p) ? "" : L.t("Нічого не грає")); font.pixelSize: 11 }
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 74
            Repeater { model: ["prev", v.p?.isPlaying ? "pause" : "play", "next"]
                Item { required property string modelData; required property int index; width: 32; height: 40
                    Icon { anchors.centerIn: parent; width: parent.index === 1 ? 24 : 18; height: width; solid: true; name: parent.modelData; tint: v.ink; scale: pm.pressed ? 0.8 : 1; Behavior on scale { NumberAnimation { duration: 160 * Load.k } } }
                    MouseArea { id: pm; anchors.fill: parent; enabled: !!v.p; cursorShape: Qt.PointingHandCursor; onClicked: parent.index === 0 ? v.p.previous() : parent.index === 1 ? v.p.togglePlaying() : v.p.next() } } } } }
    ClippingRectangle { visible: v.look === "medium"; x: 283; y: 17; width: 60; height: 136; radius: 28; color: v.soft(0.13)
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * v.loud; color: v.real || v.glass ? "#ffffff" : v.accent; Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 100; width: 24; height: 24; name: v.s.muted ? "mute" : "volume"; tint: v.loud > 0.18 ? v.real || v.glass ? "#1c1c1e" : Theme.bg : v.ink }
        MouseArea { anchors.fill: parent; preventStealing: true; onWheel: e => v.s.setVolume(v.s.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05)); onPressed: e => v.s.setVolume(1 - e.y / height); onPositionChanged: e => v.s.setVolume(Math.max(0, Math.min(1, 1 - e.y / height))) } }
}
