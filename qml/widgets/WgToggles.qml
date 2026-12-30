import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// нічне світло, тиша, звук, знімок, запис, нова шпалера
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property var acts: [["moon", s.night, () => v.s.night = !v.s.night], ["bell", s.dnd, () => v.s.dnd = !v.s.dnd], [s.muted ? "mute" : "volume", s.muted, () => { if (v.s.sink?.audio) v.s.sink.audio.muted = !v.s.sink.audio.muted }],
        ["shot", false, () => v.s.tools.capture(false, "")], ["rec", s.tools.recording, () => v.s.tools.toggle()], ["image", false, () => v.s.save("_wallRandom", true)]]
    Grid { anchors.centerIn: parent; spacing: 12; columns: v.look === "row" ? 6 : 3
        Repeater { model: 6; WgKey { required property int index; readonly property var m: v.acts[index]; width: v.look === "row" ? 42 : 48; height: width; icon: m[0]; on: m[1]; tint: v.accent; onClicked: { Sfx.pick(); m[2]() } } } }
}
