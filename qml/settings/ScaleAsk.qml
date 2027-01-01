import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// новий розмір панелі діє 15 секунд: не підтвердили, і вертається попередній. Раптом нічого не видно
Scope {
    id: a
    property var cfg
    property bool ready: false
    property bool up: false
    property real left: 1
    signal keep()
    signal back()
    readonly property int was: cfg.uiScaleWas ?? 0
    readonly property bool due: ready && was > 0 && !Screens.gone
    // панель для нового розміру перезапускається: рахуємо, коли вона вже на місці
    onDueChanged: if (due) soon.restart(); else { soon.stop(); up = false }
    function again() { if (was > 0) { up = false; soon.restart() } }
    Timer { id: soon; interval: 2000; onTriggered: { a.left = 1; a.up = true } }
    PanelWindow {
        visible: a.up
        screen: Screens.home
        anchors.bottom: true; margins.bottom: 60
        implicitWidth: 560; implicitHeight: 120; color: "transparent"; exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        NumberAnimation { target: a; property: "left"; from: 1; to: 0; duration: 15000; running: a.up; onFinished: if (a.up) a.back() }
        Rectangle {
            anchors.fill: parent; anchors.margins: 10; radius: 28; color: Theme.bg; border { width: 1; color: Theme.fade(0.16) }
            T { x: 24; anchors.verticalCenter: parent.verticalCenter; width: 44; horizontalAlignment: Text.AlignHCenter; text: Math.ceil(a.left * 15); color: a.cfg.color1; font { pixelSize: 30; bold: true } }
            Rectangle { x: 28; anchors { bottom: parent.bottom; bottomMargin: 10 } width: (parent.width - 56) * a.left; height: 3; radius: 1.5; color: a.cfg.color1 }
            T { x: 88; y: 26; width: 220; text: L.t("Лишити такий розмір?"); font { pixelSize: 16; bold: true } }
            T { x: 88; y: 50; width: 220; text: L.t("Інакше повернеться ") + a.was + "%"; font.pixelSize: 12; opacity: 0.6 }
            Row {
                anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } spacing: 8
                Btn { cfg: a.cfg; label: L.t("Повернути"); onClicked: a.back() }
                Btn { cfg: a.cfg; on: true; label: L.t("Лишити"); onClicked: a.keep() }
            }
        }
    }
}
