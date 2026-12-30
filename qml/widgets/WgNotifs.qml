import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// останні сповіщення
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
    readonly property var list: s.notes.slice(0, 4)
    function ago(t) { const m = Math.max(0, Math.floor((s.now.getTime() - t) / 60000)); return m < 1 ? L.t("щойно") : m < 60 ? m + L.t(" хв") : m < 1440 ? Math.floor(m / 60) + L.t(" год") : uk.toString(new Date(t), "d MMM") }
    Item {
        visible: v.look === "list"; anchors.fill: parent
        T { x: 22; y: 14; text: L.t("Сповіщення"); font.bold: true } T { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; text: v.s.notes.length; color: v.accent; font.bold: true }
        T { anchors.centerIn: parent; visible: !v.list.length; text: L.t("Тут поки порожньо"); opacity: 0.5 }
        Column { x: 22; y: 44; spacing: 8
            Repeater { model: v.list; Item {
                id: r
                required property var modelData
                width: 316; height: 40
                Rectangle { width: 4; height: 34; y: 2; radius: 2; color: v.accent }
                T { x: 16; width: 220; text: r.modelData.text; font.bold: true } T { x: 16; y: 20; width: 300; text: r.modelData.body || r.modelData.app; opacity: 0.6; font.pixelSize: 12; maximumLineCount: 1 }
                MouseArea { anchors.fill: parent; enabled: v.live; cursorShape: Apps.known(r.modelData) ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: Apps.show(r.modelData) }
                T { anchors.right: parent.right; text: v.ago(r.modelData.at); opacity: 0.5; font.pixelSize: 11 }
            } } }
    }
    Item {
        visible: v.look === "count"; anchors.fill: parent
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 34; width: 30; height: 30; name: "bell"; tint: v.accent }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 66; text: v.s.notes.length; font { pixelSize: 38; bold: true } }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 116; text: L.t("сповіщень"); opacity: 0.6; font.pixelSize: 11 }
    }
}
