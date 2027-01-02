import Quickshell.Hyprland
import QtQuick
import qs.qml.core

// на якому столі ШІ працює сам, поки людина деінде
Rectangle {
    id: p
    property var cfg
    property int corner: 0
    signal leave()
    signal showing()
    width: 638; height: 380; radius: 24; color: Theme.fade(0.055)
    MouseArea { anchors.fill: parent }
    T { x: 22; y: 20; text: L.t("Стіл для ШІ"); font { pixelSize: 18; bold: true } }
    Btn { anchors.right: parent.right; anchors.rightMargin: 16 + p.corner; y: 14; cfg: p.cfg; icon: "back"; label: L.t("До розмови"); onClicked: p.leave() }
    T { x: 22; y: 54; width: 594; wrapMode: Text.Wrap; elide: Text.ElideNone; opacity: 0.6
        text: L.t("ШІ працюватиме на вибраному робочому столі власними курсором і клавіатурою, а ти тим часом будеш на будь-якому іншому. Вікна на інших столах він не чіпає.") }
    Grid {
        x: 20; y: 112; columns: 5; spacing: 8
        Repeater {
            model: 10
            Rectangle {
                id: cell
                required property int index
                readonly property int n: index + 1
                readonly property bool on: Ai.space === n
                readonly property bool here: Hyprland.focusedWorkspace?.id === n
                readonly property bool used: Hyprland.workspaces.values.some(w => w.id === n && w.toplevels.values.length > 0)
                width: 113; height: 62; radius: 18
                color: on ? p.cfg.color1 : cm.containsMouse ? Theme.fade(0.15) : Theme.fade(0.07)
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                scale: cm.pressed ? 0.93 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: 9; text: cell.n; color: cell.on ? Theme.bg : Theme.text; font { pixelSize: 19; bold: true } }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: 37; font.pixelSize: 11; color: cell.on ? Theme.bg : Theme.text; opacity: cell.on ? 0.85 : 0.5
                    text: cell.on ? L.t("тут ШІ") : cell.here ? L.t("ти тут") : cell.used ? L.t("є вікна") : L.t("вільний") }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; enabled: !Ai.busy; onClicked: { Sfx.pick(); Ai.giveSpace(cell.n) } }
            }
        }
    }
    T { x: 22; y: 258; width: 594; wrapMode: Text.Wrap; elide: Text.ElideNone; opacity: 0.5; font.pixelSize: 12
        text: L.t("Програми там справжні, з твоїми акаунтами. Уперше стіл готується до хвилини: Driftline збирає свій плагін для Hyprland.") }
    T { visible: Ai.spaceFault !== ""; x: 22; y: 306; width: 594; text: Ai.spaceFault; color: "#ff8c86" }
    Row {
        visible: Ai.space > 0
        anchors.right: parent.right; anchors.rightMargin: 16; y: 332; spacing: 8
        Btn { cfg: p.cfg; icon: "window"; on: Ai.pip; label: L.t("У віконці"); onClicked: { Ai.pip = !Ai.pip; if (Ai.pip) { p.leave(); p.showing() } } }
        Btn { cfg: p.cfg; icon: "eye"; label: L.t("Показати стіл"); onClicked: { Hyprland.dispatch("hl.dsp.focus({ workspace = " + Ai.space + " })"); p.leave(); p.showing() } }
        Btn { cfg: p.cfg; label: L.t("Вимкнути стіл"); onClicked: Ai.freeSpace() }
    }
    T { visible: Ai.space > 0 && Ai.spaceFault === ""; x: 22; y: 306; width: 594; opacity: 0.7
        text: Ai.spaceBusy ? L.t("Готую стіл…") : L.t("Стіл працює") }
}
