import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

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
    readonly property var acts: [["lock", "lock", L.t("Заблокувати")], ["suspend", "moon", L.t("Сон")], ["reboot", "restart", L.t("Перезапуск")], ["poweroff", "power", L.t("Вимкнути")]]
    component Act: Rectangle {
        id: a
        property var m
        property real level: 0
        readonly property bool holding: ma.pressed && ma.containsMouse
        readonly property bool deep: level > 0.55
        radius: 20; color: ma.containsMouse ? Theme.fade(0.16) : Theme.fade(0.09)
        Behavior on color { ColorAnimation { duration: 180 * Load.k } }
        scale: holding ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back; easing.overshoot: 3 } }
        onHoldingChanged: {
            fill.stop(); drain.stop()
            if (holding) { fill.duration = 900 * (1 - level); fill.start() } else drain.start()
        }
        NumberAnimation { id: fill; target: a; property: "level"; to: 1; onFinished: { a.level = 0; v.h.power(a.m[0]) } }
        NumberAnimation { id: drain; target: a; property: "level"; to: 0; duration: 380; easing.type: Easing.OutCubic }
        // короткий клік: підказати, що треба тримати
        property bool hint: false
        Timer { id: calm; interval: 1400; onTriggered: a.hint = false }
        ClippingRectangle { anchors.fill: parent; radius: a.radius; color: "transparent"; visible: a.level > 0
            Waves { anchors.fill: parent; level: a.level * 1.16; len: 10; tint: a.m[0] === "poweroff" || a.m[0] === "reboot" ? "#ff6b6b" : v.accent } }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - 38) / 2; name: a.m[1]; tint: a.deep ? Theme.bg : Theme.text }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - 38) / 2 + 24; text: a.holding ? L.t("Тримай…") : a.hint ? L.t("Затисни") : a.m[2]; color: a.level > 0.3 ? Theme.bg : Theme.text; font.pixelSize: 10; opacity: 0.85 }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPressed: a.hint = false; onReleased: if (a.level > 0) { a.hint = true; calm.restart() } }
    }
    Grid { anchors.centerIn: parent; spacing: 6; columns: v.look === "row" ? 4 : v.look === "grid" ? 2 : 1
        Repeater { model: v.acts; Act { required property var modelData; m: modelData; width: v.look === "row" ? 64 : v.look === "grid" ? 74 : 62; height: v.look === "row" ? 78 : v.look === "grid" ? 74 : 62 } } }
}
