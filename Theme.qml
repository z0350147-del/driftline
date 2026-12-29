pragma Singleton
import Quickshell
import QtQuick
Singleton {
    property color text: "#ffffff"
    property color bg: "#141722"
    Behavior on text { ColorAnimation { duration: 350 } }
    Behavior on bg { ColorAnimation { duration: 350 } }
    // спільні відступи, радіуси, тривалості (трей і док)
    readonly property int gap: 8
    readonly property int pad: 12
    readonly property int rPanel: 22
    readonly property int rItem: 12
    readonly property int fast: 140
    readonly property int mid: 220
    function fade(a) { return Qt.rgba(text.r, text.g, text.b, a) }
}
