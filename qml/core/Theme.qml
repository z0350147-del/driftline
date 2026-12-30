pragma Singleton
import Quickshell
import QtQuick
Singleton {
    property color text: "#ffffff"
    property color bg: "#141722"
    Behavior on text { ColorAnimation { duration: 350 } }
    Behavior on bg { ColorAnimation { duration: 350 } }
    // світла тема: острів, меню й сповіщення світлі, бо текст темний
    readonly property bool light: bg.hslLightness > 0.5
    function alt(dark, bright) { return light ? bright : dark }
    function skin(kind, accent) {
        if (light) return kind === "theme" ? Qt.tint(bg, Qt.alpha(accent, 0.2)) : kind === "glass" ? Qt.alpha(bg, 0.72) : bg
        return kind === "theme" ? Qt.darker(accent, 4.5) : kind === "glass" ? "#b8000000" : "#000000"
    }
    // спільні відступи, радіуси, тривалості (трей і док)
    // шрифт великих написів на віджетах (Unbounded, OFL)
    readonly property string display: big.name
    FontLoader { id: big; source: "../../assets/fonts/Unbounded.ttf" }
    readonly property int gap: 8
    readonly property int pad: 12
    readonly property int rPanel: 22
    readonly property int rItem: 12
    readonly property int fast: 140
    readonly property int mid: 220
    function fade(a) { return Qt.rgba(text.r, text.g, text.b, a) }
}
