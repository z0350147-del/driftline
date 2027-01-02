import QtQuick
import qs.qml.core

// кнопки біля вибраного віджета: вигляд, розмір, налаштування, копія, прибрати
Rectangle {
    id: u
    property var cfg
    property var board
    property var d: null
    property bool shown: false
    property real west: 0           // скільки місця по боках зайняли панелі
    property real east: 0
    signal look(string look)
    signal tune()
    signal copy()
    signal remove()
    property var kept: null
    onDChanged: if (d) kept = d
    readonly property var looks: WidgetKit.type(kept?.type)?.looks ?? []
    readonly property int at: looks.findIndex(l => l[0] === kept?.look)
    readonly property bool clash: !!d && WidgetKit.clash(d, board.items)
    function turn(n) { look(looks[(at + n + looks.length) % looks.length][0]) }
    property real k: shown && d ? 1 : 0
    Behavior on k { NumberAnimation { duration: 200 * Load.k; easing.type: Easing.OutCubic } }
    visible: k > 0.01; opacity: k; scale: 0.94 + 0.06 * k
    readonly property var z_: kept ? WidgetKit.size(kept) : [0, 0]
    readonly property real over: (kept?.y ?? 0) - height - 18
    readonly property real below: (kept?.y ?? 0) + z_[1] + 18
    // над віджетом, інакше під ним; величезному віджету місця немає ніде, тоді всередині
    readonly property bool up: over >= 64
    width: row.width + 16; height: clash ? 78 : 52; radius: 26; color: "#000000"; border { width: 1; color: clash ? "#ff6b61" : "#26ffffff" }
    x: Math.round(Math.max(west + 12, Math.min(parent.width - east - width - 12, (kept?.x ?? 0) + (z_[0] - width) / 2)))
    y: Math.round(up ? over : below + height < parent.height - 12 ? below : Math.max(64, (kept?.y ?? 0) + 24))
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => u.board.resize(u.kept.id, u.kept.k + (w.angleDelta.y > 0 ? 0.05 : -0.05)) }
    component Line: Item { width: 11; height: 36; Rectangle { anchors.centerIn: parent; width: 1; height: 20; color: "#33ffffff" } }
    Row {
        id: row
        x: 8; y: 8; spacing: 5
        EditKnob { visible: u.looks.length > 1; cfg: u.cfg; label: "‹"; tip: L.t("Попередній вигляд"); low: !u.up; onClicked: u.turn(-1) }
        Item { width: Math.max(u.looks.length > 1 ? 104 : 60, nm.implicitWidth + 10); height: 36
            Text { id: nm; anchors.centerIn: parent; text: u.looks[u.at]?.[1] ?? ""; color: "#ffffff"; textFormat: Text.PlainText; font { pixelSize: 13; bold: true } } }
        EditKnob { visible: u.looks.length > 1; cfg: u.cfg; label: "›"; tip: L.t("Наступний вигляд"); low: !u.up; onClicked: u.turn(1) }
        Line {}
        EditKnob { cfg: u.cfg; label: "−"; width: 36; tip: L.t("Менше"); low: !u.up; onClicked: u.board.resize(u.kept.id, u.kept.k - 0.1) }
        Text { width: 42; height: 36; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: Math.round((u.kept?.k ?? 1) * 100) + "%"; color: "#ffffff"; font.pixelSize: 13 }
        EditKnob { cfg: u.cfg; label: "+"; width: 36; tip: L.t("Більше"); low: !u.up; onClicked: u.board.resize(u.kept.id, u.kept.k + 0.1) }
        Line {}
        EditKnob { cfg: u.cfg; label: L.t("Налаштувати"); onClicked: u.tune() }
        EditKnob { cfg: u.cfg; icon: "copy"; tip: L.t("Копія, Ctrl+D"); low: !u.up; onClicked: u.copy() }
        EditKnob { cfg: u.cfg; icon: "trash"; danger: true; tip: L.t("Прибрати, Delete"); low: !u.up; onClicked: u.remove() }
    }
    Text { visible: u.clash; anchors.horizontalCenter: parent.horizontalCenter; y: 51; text: L.t("Накладається на інший віджет"); color: "#ff8a80"; font.pixelSize: 12 }
}
