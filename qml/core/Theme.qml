pragma Singleton
import Quickshell
import QtQuick
Singleton {
    property color text: "#ffffff"
    property color bg: "#141722"
    // кольори міняються одразу: плавний перехід перефарбовував би всю панель щокадру. У налаштуваннях його робить Settings.blend
    // світла тема: острів, меню й сповіщення світлі, бо текст темний
    readonly property bool light: bg.hslLightness > 0.5
    function alt(dark, bright) { return light ? bright : dark }
    property real glass: 0.28       // наскільки прозорий скляний острів
    function skin(kind, accent) {
        if (light) return kind === "theme" ? Qt.tint(bg, Qt.alpha(accent, 0.2)) : kind === "glass" ? Qt.alpha(bg, 1 - glass) : bg
        return kind === "theme" ? Qt.darker(accent, 4.5) : kind === "glass" ? Qt.rgba(0, 0, 0, 1 - glass) : "#000000"
    }
    // спільні відступи, радіуси, тривалості (трей і док)
    // шрифт великих написів на віджетах (Unbounded, OFL)
    readonly property string display: big.name
    FontLoader { id: big; source: "../../assets/fonts/Unbounded.ttf" }
    // шрифт усієї панелі: порожній ключ це шрифт системи. Усі OFL, лежать у assets/fonts
    readonly property var faces: [["", L.t("Системний")], ["Onest", "Onest"], ["Manrope", "Manrope"], ["Nunito", "Nunito"], ["Rubik", "Rubik"], ["Montserrat", "Montserrat"], ["Exo2", "Exo 2"], ["RussoOne", "Russo One"], ["JetBrainsMono", "JetBrains Mono"], ["Unbounded", "Unbounded"], ["Caveat", "Caveat"]]
    property string pick: ""
    readonly property string face: pick && own.status === FontLoader.Ready ? own.name : Qt.application.font.family
    function cut(key, bold) { return !key ? "" : Qt.resolvedUrl("../../assets/fonts/" + key + (key === "Unbounded" || key === "RussoOne" ? "" : bold ? "-Bold" : "-Regular") + ".ttf") }
    FontLoader { id: own; source: faces.some(f => f[0] === pick) ? cut(pick, false) : "" }
    FontLoader { source: own.source != "" ? cut(pick, true) : "" }
    readonly property int gap: 8
    readonly property int pad: 12
    readonly property int rPanel: 22
    readonly property int rItem: 12
    readonly property int fast: 140
    readonly property int mid: 220
    function fade(a) { return Qt.rgba(text.r, text.g, text.b, a) }
}
