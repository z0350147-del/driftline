import QtQuick
import qs.qml.core

// хто відповідає: вибір, ключ і модель
Rectangle {
    id: p
    property var cfg
    property bool canLeave: false
    property int corner: 0
    property string at: ""
    readonly property string sel: at || Ai.by || "openai"
    readonly property bool typing: visible && (key.activeFocus || Ai.checking)
    readonly property bool local: sel === "ollama"
    readonly property bool owned: Ai.has.indexOf(sel) >= 0
    readonly property bool set: local ? !!Ai.known.ollama || Ai.by === "ollama" : owned
    onVisibleChanged: { key.text = ""; Ai.fault = ""; if (visible) { at = ""; Qt.callLater(peek); deal.restart() } }
    property real dealt: 1      // картки й моделі з'являються по черзі
    NumberAnimation { id: deal; target: p; property: "dealt"; from: 0; to: 1; duration: 520 }
    function step(i) { return Math.max(0, Math.min(1, dealt * 2.4 - i * 0.14)) }
    signal leave()
    signal opened(string url)
    width: 638; height: 380; radius: 24; color: Theme.fade(0.055)
    Connections { target: Ai; function onJoined() { if (p.visible) p.leave() } }
    // сховане поле не має далі ловити літери
    onSetChanged: if (set) key.focus = false
    onSelChanged: { key.text = ""; Ai.fault = ""; deal.restart(); Qt.callLater(peek) }
    // список моделей беремо свіжий, але лише коли є з чим іти
    function peek() { if (visible && set && !Ai.known[sel] && !Ai.checking) Ai.ask("models", sel) }
    function go() { if (local) Ai.ask("models", "ollama"); else if (key.text.trim()) { Ai.ask("key", sel, key.text); key.text = "" } }

    T { x: 22; y: 20; text: L.t("Хто відповідатиме"); font { pixelSize: 18; bold: true } }
    Btn { visible: p.canLeave; anchors.right: parent.right; anchors.rightMargin: 16 + p.corner; y: 14; cfg: p.cfg; icon: "back"; label: L.t("До розмови"); onClicked: p.leave() }
    Row {
        x: 20; y: 60; spacing: 10
        Repeater {
            model: [["openai", L.t("GPT, свій ключ")], ["claude", L.t("Anthropic, свій ключ")], ["gemini", L.t("Google, свій ключ")], ["ollama", L.t("На цьому комп’ютері")]]
            Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool on: p.sel === modelData[0]
                opacity: p.step(index); transform: Translate { y: 14 * (1 - p.step(card.index)) }
                width: 142; height: 66; radius: 20; color: on ? Qt.alpha(p.cfg.color1, 0.26) : cm.containsMouse ? Theme.fade(0.12) : Theme.fade(0.07); border { width: on ? 2 : 0; color: p.cfg.color1 }
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                scale: cm.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                T { x: 14; y: 13; text: Ai.who[card.modelData[0]].name; font { pixelSize: 16; bold: true } }
                T { x: 14; y: 37; width: 118; text: card.modelData[1]; font.pixelSize: 11; opacity: 0.6 }
                Icon { visible: Ai.has.indexOf(card.modelData[0]) >= 0; x: 116; y: 13; width: 16; height: 16; name: "check"; tint: p.cfg.color1 }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (Ai.checking) return; Sfx.pick(); p.at = card.modelData[0]; if (!p.set) key.forceActiveFocus() } }
            }
        }
    }

    // ── ще не підключено ──
    Column {
        visible: !p.set; x: 20; y: 144; width: 598; spacing: 12
        Row {
            spacing: 10
            Rectangle {
                visible: !p.local
                width: 440; height: 46; radius: 23; color: Theme.fade(key.activeFocus ? 0.12 : 0.07); border { width: key.activeFocus ? 2 : 0; color: p.cfg.color1 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: key.forceActiveFocus() }
                TextInput {
                    font.family: Theme.face
                    KeySound {}
                    id: key
                    anchors { fill: parent; leftMargin: 18; rightMargin: 18 } verticalAlignment: TextInput.AlignVCenter; clip: true; echoMode: TextInput.Password; color: Theme.text; font.pixelSize: 14
                    onAccepted: p.go()
                    T { visible: !key.text; anchors.verticalCenter: parent.verticalCenter; text: L.t("Встав ключ API") + "  " + Ai.who[p.sel].hint; opacity: 0.45; font.pixelSize: 14 }
                }
            }
            Btn { height: 46; cfg: p.cfg; on: true; label: Ai.checking ? L.t("Перевіряю…") : p.local ? L.t("Знайти Ollama") : L.t("Підключити"); onClicked: p.go() }
        }
        Btn { cfg: p.cfg; icon: "globe"; label: p.local ? L.t("Завантажити Ollama") : L.t("Де взяти ключ"); onClicked: p.opened(Ai.who[p.sel].site) }
        T { width: 598; wrapMode: Text.Wrap; elide: Text.ElideNone; opacity: 0.6; text: p.local ? L.t("Модель працює в тебе, без інтернету й без оплати. Нічого нікуди не надсилається.")
            : L.t("Те, що ти пишеш, іде напряму до ") + Ai.who[p.sel].name + L.t(", і платиш ти теж їм, за їхніми цінами. Ключ лежить лише на цьому комп’ютері, у файлі, який читаєш тільки ти.") }
    }

    // ── підключено: модель ──
    Item {
        visible: p.set; x: 20; y: 140; width: 598; height: 228
        T { x: 2; y: 8; text: L.t("Модель"); font { pixelSize: 15; bold: true } }
        Btn { visible: !p.local; anchors.right: parent.right; y: 0; cfg: p.cfg; icon: "trash"; label: L.t("Забути ключ"); onClicked: Ai.forget(p.sel) }
        T { visible: Ai.checking; x: 2; y: 48; text: L.t("Питаю, які є моделі…"); opacity: 0.6 }
        Flickable {
            y: 42; width: 598; height: Ai.fault ? 150 : 184; clip: true; contentHeight: names.height; boundsBehavior: Flickable.StopAtBounds
            Flow {
                id: names
                width: 598; spacing: 6
                // перемкнув того, хто відповідає: список в'їжджає заново
                move: Transition { NumberAnimation { properties: "x,y"; duration: 240; easing.type: Easing.OutCubic } }
                add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240 } NumberAnimation { property: "scale"; from: 0.7; to: 1; duration: 320; easing.type: Load.back } }
                Repeater { model: Ai.known[p.sel] ?? []; Btn { required property string modelData; cfg: p.cfg; label: modelData; on: Ai.by === p.sel && Ai.model === modelData; onClicked: { Ai.use(p.sel); Ai.choose(modelData); p.leave() } } }
            }
        }
        Btn { visible: Ai.fault !== "" && !Ai.checking; y: 194; anchors.right: parent.right; cfg: p.cfg; icon: "restart"; label: L.t("Ще раз"); onClicked: Ai.ask("models", p.sel) }
    }
    Row {
        visible: Ai.fault !== ""; x: 22; y: 340; spacing: 8
        Icon { width: 18; height: 18; name: "help"; tint: p.cfg.color1 }
        T { width: Math.min(implicitWidth, p.set ? 440 : 560); text: Ai.fault }
    }
}
