pragma Singleton
import Quickshell
import QtQuick

// вкладки меню: які є і в якому порядку. Номери ті самі, що в Dash
Singleton {
    readonly property var stock: [0, 1, 2, 3, 8, 9, 4]
    readonly property var icons: ({ 0: "menu", 1: "calendar", 2: "cloud", 3: "bell", 8: "clip", 9: "spark", 4: "power" })
    function name(id) { return ({ 0: L.t("Головна"), 1: L.t("Календар"), 2: L.t("Погода"), 3: L.t("Сповіщення"), 8: L.t("Нотатки"), 9: L.t("ШІ"), 4: L.t("Вимкнення і сон") })[id] ?? "" }
    // збережений порядок може бути старим: зайве відкидаємо, нове додаємо в кінець
    function order(cfg) {
        const a = Array.from(cfg.menuOrder ?? []).filter((id, i, l) => stock.indexOf(id) >= 0 && l.indexOf(id) === i)
        return a.concat(stock.filter(id => a.indexOf(id) < 0))
    }
    // головна складається з блоків: вимкнули всі, і вкладки немає
    readonly property var blocks: ["controls", "media", "system", "status"]
    function home(cfg) { return blocks.some(k => cfg.columns.indexOf(k) >= 0) }
    function shown(cfg, id) { return id === 0 ? home(cfg) : (id === 9 ? cfg.aiPlace === "island" || cfg.aiPlace === "both" : Array.from(cfg.menuHide ?? []).indexOf(id) < 0) }
}
