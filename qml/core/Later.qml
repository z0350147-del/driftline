import QtQuick

// Loader, що чекає своєї черги (див. Turn)
Loader {
    id: l
    property bool want: true
    property bool ready: false
    active: want && ready
    Component.onCompleted: if (want) Turn.ask(l)
    onWantChanged: { Turn.leave(l); ready = false; if (want) Turn.ask(l) }
    Component.onDestruction: Turn.leave(l)
}
