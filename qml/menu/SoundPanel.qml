import Quickshell.Services.Pipewire
import QtQuick
import qs.qml.core

Flickable {
    id: sp
    property var cfg
    property var s
    clip: true
    contentHeight: col.height
    boundsBehavior: Flickable.StopAtBounds

    readonly property var audio: Pipewire.nodes.values.filter(n => n.audio && !n.name.includes("driftline_eq"))
    readonly property var outputs: audio.filter(n => n.isSink && !n.isStream)
    readonly property var apps: audio.filter(n => n.properties["media.class"] === "Stream/Output/Audio")
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: sp.audio }

    component Head: T { height: 24; verticalAlignment: Text.AlignBottom; color: sp.cfg.color1; font { pixelSize: 13; bold: true } }
    component Level: Rectangle {
        id: lv
        property var node
        property string title
        width: sp.width; height: 56; radius: 18; color: Theme.fade(0.05)
        T { x: 16; y: 8; width: parent.width - 120; text: lv.title }
        T { anchors.right: mute.left; anchors.rightMargin: 12; y: 8; text: Math.round((lv.node?.audio?.volume ?? 0) * 100) + "%"; opacity: 0.65 }
        Slide {
            cfg: sp.cfg; x: 16; y: 28; width: parent.width - 116
            value: lv.node?.audio?.volume ?? 0; active: !lv.node?.audio?.muted
            onMoved: v => { if (lv.node?.audio) lv.node.audio.volume = v }
        }
        Rectangle {
            id: mute
            anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
            width: 40; height: 40; radius: 20
            color: lv.node?.audio?.muted ? sp.cfg.color1 : Theme.fade(mm.containsMouse ? 0.18 : 0.08)
            Behavior on color { ColorAnimation { duration: 180 * Load.k } }
            Icon { anchors.centerIn: parent; name: lv.node?.audio?.muted ? "mute" : "volume"; tint: lv.node?.audio?.muted ? Theme.bg : Theme.text }
            MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); if (lv.node?.audio) lv.node.audio.muted = !lv.node.audio.muted } }
        }
    }

    Column {
        id: col
        width: sp.width; spacing: 7

        Head { text: L.t("Куди грати") }
        Repeater {
            model: sp.outputs
            Rectangle {
                id: out
                required property var modelData
                readonly property bool on: sp.s.eq.device === modelData.name
                width: sp.width; height: 40; radius: on ? 13 : 20
                color: on ? sp.cfg.color1 : Theme.fade(om.containsMouse ? 0.14 : 0.06)
                Behavior on radius { NumberAnimation { duration: 250 * Load.k } }
                Behavior on color { ColorAnimation { duration: 200 * Load.k } }
                T { x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; text: out.modelData.description || out.modelData.name; color: out.on ? Theme.bg : Theme.text }
                MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); sp.s.eq.useDevice(out.modelData) } }
            }
        }

        Head { text: L.t("Програми") }
        T { visible: sp.apps.length === 0; text: L.t("Зараз ніщо не грає"); opacity: 0.6 }
        Repeater {
            model: sp.apps
            Level {
                required property var modelData
                node: modelData
                title: modelData.properties["application.name"] || modelData.description || modelData.name
            }
        }

        Head { text: L.t("Мікрофон"); visible: !!sp.mic }
        Level { visible: !!sp.mic; node: sp.mic; title: sp.mic?.description ?? "" }
    }
}
