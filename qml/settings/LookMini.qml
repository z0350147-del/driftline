import QtQuick
import Quickshell.Widgets
import qs.qml.core
import qs.qml.widgets

// вигляд у мініатюрі: готовий знімок, а якщо його нема, місця віджетів у його кольорах
ClippingRectangle {
    id: m
    property var look
    readonly property color ink: "#" + (look?.c[2] ?? "ffffff")
    readonly property color tint: "#" + (look?.c[0] ?? "ffffff")
    radius: 17; color: "#" + (look?.c[1] ?? "000000")
    Item {
        anchors.fill: parent; visible: pic.status !== Image.Ready
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(m.tint, 0.35) } GradientStop { position: 1; color: Qt.alpha(m.tint, 0.06) } } }
        Repeater {
            model: m.look?.desk.length ? Shared.widgets(m.look.desk) : m.look?.lock ? Shared.widgets(m.look.lock, true) : []
            Rectangle {
                required property var modelData
                readonly property real f: m.width / 1920
                readonly property var s: WidgetKit.size(modelData)
                x: modelData.x * f; y: modelData.y * f; width: s[0] * f; height: s[1] * f; radius: Math.min(height / 2, 16 * f * modelData.k)
                color: modelData.bare ? Qt.alpha(m.ink, 0.22) : Qt.alpha(m.look.c[1] ? "#" + m.look.c[1] : "#000000", 0.75); border { width: 1; color: Qt.alpha(m.ink, 0.2) }
                Rectangle { x: parent.width * 0.12; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.4; height: Math.max(2, Math.min(5, parent.height * 0.2)); radius: height / 2; color: m.tint }
            }
        }
    }
    Image { id: pic; anchors.fill: parent; asynchronous: true; mipmap: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 640; source: m.look?.pic ? "file://" + encodeURI(m.look.pic) : ""; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } }
}
