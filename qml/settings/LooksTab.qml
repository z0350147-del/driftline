import QtQuick

// вкладка сторінки «Готові вигляди»: будується частинами, коли її вперше відкрили, і лишається напоготові
Loader {
    id: l
    property var page
    property bool lock
    property bool on: false
    readonly property bool shown: page.visible && page.lock === lock
    onShownChanged: if (shown) on = true
    Component.onCompleted: if (shown) on = true
    active: on; asynchronous: true; visible: page.lock === lock
    sourceComponent: Tiles { page: l.page; lock: l.lock }
}
