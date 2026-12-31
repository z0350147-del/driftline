import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// власний курсор ШІ: видно, куди він цілиться, а твій вказівник лишається твоїм. Клацнути крізь нього можна; ловить лише кнопку «Зупинити»
PanelWindow {
    id: w
    required property var modelData
    property var cfg
    screen: modelData
    readonly property var to: Ai.pointer
    readonly property bool here: !!to && to.mon === modelData.name
    readonly property bool shown: !!to && !Ai.looking
    visible: Ai.busy && shown
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "driftline-ai-cursor"
    mask: Region { item: stop.visible ? stop : null }

    // точки Hyprland -> точки панелі
    readonly property real k: Screens.of(modelData)
    readonly property real tx: here ? to.x / k : width / 2
    readonly property real ty: here ? to.y / k : height / 2

    onToChanged: if (here && to.press) press.restart()

    Item {
        id: arrow
        visible: w.here
        x: w.tx; y: w.ty
        Behavior on x { NumberAnimation { duration: 380; easing.type: Easing.InOutCubic } }
        Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.InOutCubic } }
        Rectangle {
            id: ripple
            anchors.centerIn: parent; width: 44; height: 44; radius: 22; color: "transparent"; border { width: 3; color: w.cfg.color1 }
            opacity: 0
            SequentialAnimation {
                id: press
                PauseAnimation { duration: 380 }
                ParallelAnimation {
                    NumberAnimation { target: ripple; property: "scale"; from: 0.2; to: 1.2; duration: 420; easing.type: Easing.OutCubic }
                    NumberAnimation { target: ripple; property: "opacity"; from: 1; to: 0; duration: 420 }
                }
            }
        }
        Canvas {
            width: 24; height: 30
            property color ink: w.cfg.color1
            onInkChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"); c.reset()
                c.beginPath(); c.moveTo(1, 1); c.lineTo(1, 23); c.lineTo(7, 18); c.lineTo(11, 28); c.lineTo(16, 26); c.lineTo(12, 17); c.lineTo(20, 17); c.closePath()
                c.fillStyle = ink; c.fill(); c.lineWidth = 2; c.strokeStyle = "white"; c.stroke()
            }
        }
        Rectangle {
            x: 18; y: 26; width: tag.implicitWidth + 16; height: 22; radius: 11; color: w.cfg.color1
            T { id: tag; anchors.centerIn: parent; text: L.t("ШІ"); color: Theme.bg; font { pixelSize: 12; bold: true } }
        }
    }
    // зупинка під рукою, поки меню сховане; тримається подалі від курсора ШІ
    Rectangle {
        id: stop
        visible: w.here
        x: (w.width - width) / 2
        y: w.ty < 140 ? w.height - height - 120 : 70
        width: line.width + 32; height: 38; radius: 19; color: Qt.tint(Theme.bg, Theme.fade(sm.containsMouse ? 0.2 : 0.1)); border { width: 2; color: w.cfg.color1 }
        Row {
            id: line
            anchors.centerIn: parent; spacing: 9
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 11; height: 11; radius: 3; color: w.cfg.color1 }
            T { anchors.verticalCenter: parent.verticalCenter; text: L.t("Зупинити ШІ"); font.bold: true }
        }
        MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ai.stop() }
    }
}
