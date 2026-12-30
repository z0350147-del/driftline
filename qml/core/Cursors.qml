pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// курсори на вибір. Одягає їх cursor.sh; Bibata спершу качається
Singleton {
    id: c
    readonly property var list: [
        ["bibata", L.t("Чорний")], ["ice", L.t("Білий")], ["amber", L.t("Бурштиновий")], ["sharp", L.t("Гострий")], ["system", L.t("Як було до Driftline")],
        ["dark", L.t("Темний")], ["white", L.t("Світлий")], ["classic", L.t("Класичний")], ["slim", L.t("Тонкий")], ["glass", L.t("Скляний")],
        ["violet", L.t("Фіолетовий")], ["wave", L.t("Синій")], ["sunset", L.t("Захід сонця")], ["neon", L.t("Неон")], ["candy", L.t("Рожевий")]
    ]
    readonly property var bibata: ["bibata", "ice", "amber", "sharp"]
    function pic(id, part) { return Qt.resolvedUrl("../../assets/cursors/" + (bibata.indexOf(id) >= 0 ? "bibata/" : "") + id + "-" + part + ".png") }
    property string busy: ""        // що саме зараз одягається
    property string failed: ""      // що не вдалось
    property string worn: ""        // що вдягнено насправді
    property var next: null
    property string back: ""        // не вдалось, повертаємо цей: напис про невдачу ще лишається
    Timer { id: calm; interval: 4000; onTriggered: c.failed = "" }
    signal undo(string id)
    function wear(id, size) {
        if (run.running) { next = [id, size]; return }
        busy = id; run.command = ["bash", Quickshell.shellPath("scripts/cursor.sh"), id, String(size)]; run.running = true
    }
    function hide(sec, typing) { Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/cursor.sh"), "hide", String(sec), String(typing)]) }
    Process {
        id: run
        onExited: code => {
            const id = c.busy; c.busy = ""
            if (code === 0) { c.worn = id; if (id !== c.back) c.failed = ""; c.back = "" }
            if (c.next) { const n = c.next; c.next = null; c.wear(n[0], n[1]) }
            else if (code !== 0) { c.failed = id; calm.restart(); if (c.worn && c.worn !== id) { c.back = c.worn; c.undo(c.worn) } }
        }
    }
}
