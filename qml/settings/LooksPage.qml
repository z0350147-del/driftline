import QtQuick
import Quickshell
import qs.qml.core
import qs.qml.widgets

// готові вигляди: клацнув картку, і вона вже на столі або на екрані блокування
Item {
    id: p
    property var cfg
    property bool lock: false
    property size desk             // розмір екрана, під який розкладаємо
    signal changed(string key, var value)
    readonly property var worn: visible ? WidgetSets.worn(cfg, lock, desk.width, desk.height) : null
    readonly property var mine: visible ? WidgetSets.mine(cfg, lock) : null
    Connections { target: Shared; enabled: p.visible; function onPacked(code) { p.changed("_link", Shared.site + "#new=" + code) } }
    onLockChanged: { list.contentY = 0; Shots.lock = lock }
    Rectangle {
        width: 808; height: 66; radius: 20; color: Theme.fade(0.055)
        T { x: 22; y: 13; width: keys.x - 34; elide: Text.ElideRight; font { pixelSize: 15; bold: true } text: L.t("Зараз: ") + (p.worn ? p.worn.name : L.t("своя розкладка")) }
        T { x: 22; y: 36; width: keys.x - 34; elide: Text.ElideRight; font.pixelSize: 12; opacity: 0.6; text: p.worn && p.mine ? L.t("Твоя попередня розкладка збережена") : L.t("Натисни на картку, і вона одразу стане на місце") }
        Row { id: keys; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 10
            Btn { visible: p.mine !== null; cfg: p.cfg; icon: "back"; label: L.t("Повернути мою"); onClicked: WidgetSets.back(p.cfg, p.lock, (k, v) => p.changed(k, v)) }
            // на «Спільноті» одразу відкривається сайт, тому кнопка тут, де її видно
            Btn { visible: !p.lock; cfg: p.cfg; icon: "share"; label: L.t("Опублікувати мій присет"); onClicked: Shared.pack(p.cfg, L.t("Мій вигляд"), "", p.desk) }
            Btn { cfg: p.cfg; on: true; label: L.t("Відкрити редактор"); onClicked: p.changed(p.lock ? "_widgetEditLock" : "_widgetEdit", 0) } }
    }
    Flickable {
        id: list
        y: 78; width: 808; height: parent.height - y; clip: true; boundsBehavior: Flickable.StopAtBounds; contentHeight: grid.height + 14
        // обидві вкладки лишаються напоготові, будуються частинами
        Item {
            id: grid
            readonly property var cur: p.lock ? locks : desks
            height: cur.height
            LooksTab { id: desks; page: p; lock: false }
            LooksTab { id: locks; page: p; lock: true }
        }
    }
    onVisibleChanged: Shots.open += visible ? 1 : -1
}
