import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// годинники незвичного вигляду; оновлюються раз на хвилину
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
    readonly property int hh: s.now.getHours()
    readonly property int mm: s.now.getMinutes()
    readonly property real dayPart: (hh * 60 + mm) / 1440
    // планети: ближня це години, дальня хвилини
    component Planet: Item {
        id: p
        property real part
        property real reach
        property real size
        property color tint
        anchors.centerIn: parent; width: reach * 2; height: width
        rotation: part * 360
        Behavior on rotation { RotationAnimation { direction: RotationAnimation.Clockwise; duration: 900 * Load.k; easing.type: Load.back } }
        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 1.5; color: Theme.fade(0.16) } }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -height / 2; width: p.size; height: width; radius: width / 2; color: p.tint }
    }
    Item {
        visible: v.look === "orbit"; anchors.fill: parent
        Planet { reach: 98; part: v.mm / 60; size: 18; tint: Theme.text }
        Planet { reach: 70; part: (v.hh % 12 + v.mm / 60) / 12; size: 26; tint: v.accent }
        Rectangle { anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: Qt.alpha(v.accent, 0.18) }
        T { anchors.centerIn: parent; text: Qt.formatTime(v.s.now, "HH:mm"); font { pixelSize: 24; bold: true } }
    }
    Item {
        visible: v.look === "scale"; anchors.fill: parent
        T { x: 22; y: 14; text: Qt.formatTime(v.s.now, "HH:mm"); font { pixelSize: 26; bold: true } }
        T { anchors.right: parent.right; anchors.rightMargin: 22; y: 22; text: L.t("Минуло дня: ") + Math.round(v.dayPart * 100) + "%"; opacity: 0.6 }
        Row { x: 22; y: 58; spacing: 5; Repeater { model: 48
            Rectangle { required property int index; readonly property bool on: index / 48 <= v.dayPart; width: 3; height: index % 12 === 0 ? 30 : 20; radius: 1.5; anchors.verticalCenter: parent?.verticalCenter; color: on ? v.accent : Theme.fade(0.18) } } }
        Repeater { model: 4; T { required property int index; x: 22 + index * 96; y: 92; text: String(index * 6).padStart(2, "0"); font.pixelSize: 10; opacity: 0.5 } }
    }
    Row {
        visible: v.look === "binary"; anchors.centerIn: parent; spacing: 18
        Repeater { model: 4; Column {
            id: bc
            required property int index
            readonly property int n: Number(Qt.formatTime(v.s.now, "HHmm").charAt(index))
            spacing: 8
            Repeater { model: 4; Rectangle { required property int index; readonly property bool on: (bc.n >> (3 - index)) & 1; width: 22; height: 22; radius: 11; color: on ? v.accent : Theme.fade(0.1); scale: on ? 1 : 0.7
                Behavior on color { ColorAnimation { duration: 300 * Load.k } } Behavior on scale { NumberAnimation { duration: 400 * Load.k; easing.type: Load.back } } } }
            T { width: 22; horizontalAlignment: Text.AlignHCenter; text: bc.n; opacity: 0.6; font.bold: true }
        } }
    }
}
