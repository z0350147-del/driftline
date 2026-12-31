import Quickshell
import QtQuick
import qs.qml.core
import qs.qml.ai

// сторінка «Додатки»: що можна поставити, відкрити або прибрати
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    onVisibleChanged: if (visible) Addons.look()
    Connections { target: Quickshell; function onReloadCompleted() { Addons.look() } }

    readonly property var list: [
        { id: "slack", icon: "folder", name: "Slackwater", text: L.t("Файловий менеджер у кольорах теми, відкривається з SUPER + E. У ньому ж програми вибирають файли"),
            on: Addons.slack === "on", state: Addons.busy ? ({ fetch: L.t("Завантажую"), pkgs: L.t("Ставлю програми. Введи пароль, якщо спитає"), link: L.t("Підключаю") })[Addons.phase] ?? ""
                : Addons.why || (({ on: L.t("Встановлено"), here: L.t("Є на комп’ютері, але вимкнений"), soon: L.t("Скоро вийде"), offline: L.t("Немає зв’язку з GitHub"), busy: L.t("У теці driftline-slack поруч уже лежить щось інше"), "new": L.t("Не встановлено") })[Addons.slack] ?? ""),
            can: Addons.slack === "new" || Addons.slack === "here" },
        { id: "ai", icon: "spark", name: L.t("Чат зі ШІ"), text: L.t("У головному меню й збоку екрана. Працює з твоїм ключем OpenAI, Claude чи Gemini або з Ollama на цьому комп’ютері"),
            on: p.cfg.aiPlace !== "off", state: p.cfg.aiPlace === "off" ? L.t("Вимкнено") : Ai.ready ? L.t("Підключено: ") + Ai.model : L.t("Увімкнено, ключа ще немає"), can: true },
        { id: "term", icon: "text", name: L.t("Термінал Driftline"), text: L.t("Kitty і fish: слід за курсором, кольори теми, коротке запрошення. Твої налаштування лишаються"),
            on: p.cfg.driftTerm, state: p.cfg.driftTerm ? L.t("Увімкнено") : L.t("Вимкнено"), can: true }
    ]
    function put(id) { if (id === "slack") Addons.install(); else if (id === "ai") p.changed("aiPlace", "both"); else p.changed("driftTerm", true) }
    function drop(id) { if (id === "slack") Addons.remove(); else if (id === "ai") p.changed("aiPlace", "off"); else p.changed("driftTerm", false) }
    function show(id) {
        if (id === "slack") { Addons.open(); p.changed("_away", 0) }
        else if (id === "ai") p.changed("_run", "menu open 9")
        else { Screens.run(["bash", Quickshell.shellPath("scripts/open.sh"), "terminal"]); p.changed("_away", 0) }
    }
    // два розділи; картка сама переїжджає, коли її встановили чи прибрали
    readonly property var have: [0, 1, 2].filter(i => list[i].on)
    readonly property var more: [0, 1, 2].filter(i => !list[i].on)
    readonly property int split: have.length ? 34 + have.length * 140 + 8 : 0
    function place(i) { const h = have.indexOf(i); return h >= 0 ? 34 + h * 140 : split + 34 + more.indexOf(i) * 140 }
    T { visible: p.have.length > 0; x: 6; y: 4; text: L.t("Встановлено"); opacity: 0.6; font { pixelSize: 14; bold: true } }
    T { x: 6; y: p.split + 4; text: L.t("Встановити"); opacity: 0.6; font { pixelSize: 14; bold: true } Behavior on y { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } } }
    Rectangle {
        visible: p.more.length === 0; y: p.split + 34; width: 808; height: 60; radius: 24; color: Theme.fade(0.035)
        T { anchors.centerIn: parent; text: L.t("Усе вже встановлено. Нові додатки з’являться тут"); opacity: 0.6 }
    }
    Item {
        width: 808; height: p.split + 34 + (p.more.length ? p.more.length * 140 : 72)
        Repeater {
            model: p.list.length
            Rectangle {
                id: card
                required property int index
                readonly property var it: p.list[index]
                readonly property bool work: it.id === "slack" && Addons.busy
                y: p.place(index); width: 808; height: 128; radius: 28;
                Behavior on y { enabled: p.visible; NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                color: Theme.fade(0.055)
                transform: Appear { from: 30; delay: card.index * 70; key: p.visible }
                Rectangle {
                    x: 22; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72; radius: 24; color: card.it.on ? p.cfg.color1 : Qt.alpha(p.cfg.color1, 0.18); Behavior on color { ColorAnimation { duration: 260 } }
                    Icon { anchors.centerIn: parent; width: 34; height: 34; name: card.it.icon; tint: card.it.on ? Theme.bg : p.cfg.color1 }
                }
                T { x: 114; y: 18; text: card.it.name; font { pixelSize: 18; bold: true } }
                T { x: 114; y: 44; width: 420; text: card.it.text; wrapMode: Text.Wrap; maximumLineCount: 2; opacity: 0.65 }
                T { x: 114; y: 92; width: 420; text: card.it.state; color: card.it.on && !card.work ? p.cfg.color1 : Theme.text; opacity: card.it.on || card.work ? 1 : 0.55; font.pixelSize: 12 }
                Row {
                    visible: card.it.on && !card.work; anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Btn { height: 44; cfg: p.cfg; on: true; label: L.t("Відкрити"); onClicked: p.show(card.it.id) }
                    Btn { height: 44; cfg: p.cfg; label: L.t("Прибрати"); onClicked: p.drop(card.it.id) }
                }
                HoldBtn {
                    visible: card.it.id === "slack" && (card.work || !card.it.on && card.it.can); cfg: p.cfg; anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter
                    label: card.work ? L.t("Ставлю") : L.t("Встановити"); icon: "down"; busy: card.work; progress: ({ fetch: 0.35, pkgs: 0.7, link: 0.95 })[Addons.phase] ?? 0; onHeld: p.put("slack")
                }
                Btn { visible: card.it.id === "slack" && !card.work && Addons.slack === "offline"; height: 44; anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter; cfg: p.cfg; icon: "restart"; label: L.t("Ще раз"); onClicked: Addons.look() }
                Btn { visible: card.it.id !== "slack" && !card.it.on; height: 44; anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter; cfg: p.cfg; on: true; label: L.t("Встановити"); onClicked: p.put(card.it.id) }
            }
        }
        T { x: 6; y: parent.height; width: 796; text: L.t("Прибране не стирається: файли, розмови й налаштування лишаються, доки ти сам їх не видалиш"); opacity: 0.5; font.pixelSize: 12 }
    }
}
