import QtQuick

// набраний пароль у вибраному вигляді (cfg.lockPass). Версії: Pass*.qml
Item {
    id: li
    property string look: "shapes"
    property int length: 0
    property color a
    property color b
    property bool busy: false
    property bool bad: false
    property bool good: false
    property bool blind: false
    readonly property bool caret: view.item?.caret ?? false
    readonly property real end: view.item?.end ?? 0
    readonly property var kinds: ({ shapes: "PassShapes", dots: "PassDots", wave: "PassWave", line: "PassLine", code: "PassCode", hide: "PassHide" })
    Loader {
        id: view
        anchors.fill: parent
        source: Qt.resolvedUrl((li.kinds[li.look] ?? "PassShapes") + ".qml")
        onLoaded: { for (const k of ["a", "b", "busy", "bad", "good", "blind", "length"]) item[k] = Qt.binding(() => li[k]) }
    }
}
