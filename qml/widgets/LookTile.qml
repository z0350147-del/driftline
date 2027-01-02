import QtQuick
import qs.qml.core

// плитка з живим віджетом: у каталозі редактора і серед виглядів вибраного віджета
Rectangle {
    id: t
    property var cfg
    property var s
    property var h
    property var o              // { type, look, name, w, h, text }
    property bool sel: false
    property int count: 0       // скільки таких уже стоїть
    property bool live: true
    property bool grab: false   // можна витягти на стіл
    signal picked()
    signal pulled(var at)       // тягнуть; at: точка в координатах плитки
    signal dropped(bool done)
    radius: 20; readonly property bool ios: WidgetKit.ios(o?.type)     // їхні картки самі темні, тому тло світліше
    color: m.containsMouse ? ios ? "#48484c" : "#2c2c2e" : ios ? "#313135" : "#1c1c1e"
    Behavior on color { ColorAnimation { duration: 160 * Load.k } }
    border { width: sel ? 2 : 0; color: cfg.color1 }
    scale: m.pressed && !m.away ? 0.96 : 1; Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
    Item {
        width: parent.width; height: parent.height - 26
        Later {
            anchors.centerIn: parent; anchors.verticalCenterOffset: 3
            sourceComponent: WidgetFace { cfg: t.cfg; s: t.s; h: t.h; d: t.o; live: t.live; enabled: false; k: Math.min((t.width - 24) / t.o.w, (t.height - 44) / t.o.h, 0.8) }
        }
    }
    Text { x: 8; width: parent.width - 16; y: parent.height - 23; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText; text: t.o.name; color: t.sel ? t.cfg.color1 : "#e6ffffff"; font { pixelSize: 12; bold: t.sel } }
    Rectangle { visible: t.count > 0; x: parent.width - 28; y: 8; width: 20; height: 20; radius: 10; color: t.cfg.color1; Text { anchors.centerIn: parent; text: t.count; color: Theme.bg; font { pixelSize: 11; bold: true } } }
    MouseArea {
        id: m
        property point from
        property bool away: false
        anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: away ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        onPressed: e => { from = Qt.point(e.x, e.y); away = false }
        onPositionChanged: e => {
            if (!pressed || !t.grab) return
            if (!away && Math.hypot(e.x - from.x, e.y - from.y) > 12) away = true
            if (away) t.pulled(Qt.point(e.x, e.y))
        }
        onReleased: if (away) t.dropped(true)
        onCanceled: { if (away) t.dropped(false); away = false }
        onClicked: if (away) away = false; else { Sfx.pick(); t.picked() }
    }
}
