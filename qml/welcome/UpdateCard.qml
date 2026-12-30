import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// звіт посеред екрана після оновлення: що змінилось
Scope {
    id: card
    property var cfg
    property bool may: false        // нічого не заважає: не гра, не замок, нічого не відкрито
    property bool open: false
    readonly property bool due: may && Updates.known.report === Updates.version
    onDueChanged: if (due) wait.restart(); else wait.stop()
    Timer { id: wait; interval: 900; onTriggered: { card.open = true; Sfx.play("open") } }
    function close() { Updates.keep({ report: "" }); open = false }

    // монітор із вікном від’єднали: показуємо його наново на тому, що лишився
    property bool lost: false
    Timer { id: again; interval: 400; onTriggered: lost = false }
    LazyLoader {
        active: card.open && !lost
        PanelWindow {
            property bool seen: false
            onBackingWindowVisibleChanged: if (backingWindowVisible) seen = true; else if (seen && card.open) Qt.callLater(() => { lost = true; again.restart() })
            anchors { top: true; bottom: true; left: true; right: true }
            exclusiveZone: Screens.over
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "driftline-update"
            // не перехоплює набір: картка з'являється сама
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            Rectangle {
                anchors.fill: parent; color: "#99000000"; focus: true
                Keys.onEscapePressed: card.close()
                NumberAnimation on opacity { from: 0; to: 1; duration: 260 }
                MouseArea { anchors.fill: parent; onClicked: card.close() }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 560; height: col.height + 56; radius: 32
                color: "#" + String(card.cfg.background).slice(-6)
                border { width: 1; color: Theme.fade(0.14) }
                transform: Appear { from: 50 }
                MouseArea { anchors.fill: parent }
                Column {
                    id: col
                    x: 28; y: 28; width: parent.width - 56; spacing: 14
                    Logo { anchors.horizontalCenter: parent.horizontalCenter; width: 92; height: 92; c1: card.cfg.color1 }
                    T { width: parent.width; horizontalAlignment: Text.AlignHCenter; font { pixelSize: 24; bold: true } text: L.t("Driftline оновлено до ") + Updates.version }
                    T { text: L.t("Що нового"); font { pixelSize: 15; bold: true } topPadding: 4 }
                    Flickable {
                        width: parent.width; height: Math.min(320, lines.height); contentHeight: lines.height; clip: true; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: lines
                            width: parent.width; spacing: 10
                            Repeater {
                                model: Updates.news
                                Item {
                                    id: li
                                    required property string modelData
                                    required property int index
                                    width: lines.width; height: lt.height
                                    transform: Appear { from: 16; delay: 180 + li.index * 60 }
                                    Rectangle { x: 2; y: 6; width: 8; height: 8; radius: 4; color: card.cfg.color1 }
                                    T { id: lt; x: 24; width: parent.width - 24; text: li.modelData; font.pixelSize: 14; wrapMode: Text.Wrap; elide: Text.ElideNone }
                                }
                            }
                        }
                    }
                    Btn { anchors.horizontalCenter: parent.horizontalCenter; cfg: card.cfg; on: true; width: 220; height: 48; icon: "check"; label: L.t("Добре"); onClicked: card.close() }
                }
            }
        }
    }
}
