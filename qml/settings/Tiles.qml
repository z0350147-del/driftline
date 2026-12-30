import QtQuick
import qs.qml.widgets

// сітка карток для сторінки «Готові вигляди»
Grid {
    id: g
    property var page
    property bool lock
    columns: 3; spacing: 11
    Repeater { model: g.lock ? WidgetSets.locks : WidgetSets.desks
        SetTile { required property var modelData; required index; cfg: g.page.cfg; set: modelData; lock: g.lock; sel: g.page.lock === g.lock && g.page.worn?.id === modelData.id
            onPicked: WidgetSets.wear(set, g.lock, g.page.cfg, g.page.desk.width, g.page.desk.height, (k, v) => g.page.changed(k, v)) } }
}
