pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// мови: ключ це український рядок, переклади лежать у lang/*.json
Singleton {
    id: l
    property string lang: "en"
    readonly property var all: [["English", "en"], ["Українська", "uk"], ["Polski", "pl"], ["Deutsch", "de"], ["Español", "es"]]
    readonly property var loc: Qt.locale(({ uk: "uk_UA", pl: "pl_PL", de: "de_DE", es: "es_ES" })[lang] ?? "en_GB")
    FileView { id: file; path: Quickshell.shellPath("lang/" + l.lang + ".json"); blockLoading: true; printErrors: false }
    readonly property var words: { try { return JSON.parse(file.text()) } catch (e) { return {} } }
    // пробіли по краях лишаються як були; чого немає в словнику, показуємо як є
    function t(s) {
        if (lang === "uk") return s
        const k = s.trim(), w = words[k]
        return w === undefined ? s : k === s ? w : s.replace(k, () => w)
    }
}
