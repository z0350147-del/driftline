import QtQuick
import qs.qml.core

// ШІ просить дозволу: що саме він зробить, рядок за рядком. Без «Дозволити» нічого не станеться
Rectangle {
    id: c
    property var cfg
    property var it: null       // { ask, path, kind, lines: [[знак, номер, текст]], grant, scope }
    readonly property string kind: it?.kind ?? ""
    readonly property string to: Ai.by === "ollama" ? L.t("Це лишиться на твоєму комп’ютері.") : L.t("Це побачить ") + (Ai.who[Ai.by]?.name ?? "") + "."
    readonly property var about: ({
        edit: ["pen", L.t("Змінити файл"), "", L.t("усі зміни файлів")], "new": ["file", L.t("Створити файл"), "", L.t("усі зміни файлів")],
        "delete": ["trash", L.t("Видалити"), L.t("Повернути можна буде під відповіддю."), L.t("усі видалення")], move: ["folder", L.t("Перенести"), "", L.t("усі перенесення")],
        run: ["bolt", L.t("Виконати команду"), L.t("Команда може все, що можеш ти, і кнопка «Повернути» її не скасує."), L.t("усі команди")],
        click: ["cursor", L.t("Клацнути"), L.t("Курсор на екрані показує, куди саме."), L.t("миша й клавіатура")],
        cursor: ["cursor", L.t("Поворухнути курсором"), L.t("Курсор на екрані показує, куди саме."), L.t("миша й клавіатура")],
        scroll: ["cursor", L.t("Прогорнути"), L.t("Курсор на екрані показує, куди саме."), L.t("миша й клавіатура")],
        type: ["keys", L.t("Надрукувати"), L.t("Текст піде в активне вікно."), L.t("миша й клавіатура")],
        keys: ["keys", L.t("Натиснути клавіші"), L.t("Клавіші підуть в активне вікно."), L.t("миша й клавіатура")],
        close: ["window", L.t("Закрити вікно"), "", L.t("вікна й програми")], window: ["grid", L.t("Змінити вікно"), "", L.t("вікна й програми")],
        app: ["apps", L.t("Відкрити програму"), "", L.t("вікна й програми")], link: ["globe", L.t("Відкрити сторінку"), "", L.t("вікна й програми")],
        page: ["globe", L.t("Прочитати сторінку"), L.t("Сайт побачить звичайне відвідування."), L.t("вікна й програми")], download: ["down", L.t("Завантажити з інтернету"), L.t("Файл ляже в теку, сам не відкриється."), L.t("вікна й програми")],
        media: ["note", L.t("Керувати музикою"), "", L.t("вікна й програми")], sound: ["volume", L.t("Змінити звук чи яскравість"), "", L.t("вікна й програми")],
        panel: ["island", L.t("Скористатись панеллю"), "", L.t("вікна й програми")], remind: ["bell", L.t("Поставити нагадування"), "", L.t("вікна й програми")],
        settings: ["desk", L.t("Змінити налаштування"), "", L.t("зміни налаштувань")],
        copy: ["clip", L.t("Скопіювати текст"), "", L.t("вікна й програми")], info: ["desk", L.t("Подивитись стан комп’ютера"), to, L.t("вікна й програми")],
        screen: ["eye", L.t("Подивитись на екран"), L.t("Меню на мить сховається.") + " " + to, L.t("екран")],
        open: ["folder", L.t("Відкрити"), (it?.grant?.key ? L.t("Там можуть бути ключі або паролі.") + " " : Ai.dir ? L.t("Це поза вибраною текою.") + " " : "") + to, it?.scope ?? ""]
    })[kind] ?? ["help", "", "", ""]
    readonly property var lines: it?.lines ?? []
    readonly property int plus: lines.filter(l => l[0] === "+").length
    readonly property int minus: lines.filter(l => l[0] === "-").length
    signal answer(bool ok, bool always)
    width: 602; height: visible ? 54 + (list.visible ? list.height + 6 : 0) + note.height + 46 : 0; radius: 20; color: Theme.fade(0.07); border { width: 2; color: Qt.alpha(cfg.color1, 0.7) }
    transform: Translate { id: lift }
    // картка з'являється там, де щойно була попередня: випадковий другий клац не має її дозволити
    onItChanged: if (it) { hop.restart(); calm.restart() }
    Timer { id: calm; interval: 500 }
    ParallelAnimation {
        id: hop
        NumberAnimation { target: c; property: "opacity"; from: 0; to: 1; duration: 180 }
        NumberAnimation { target: lift; property: "y"; from: 18; to: 0; duration: 320; easing.type: Easing.OutBack }
    }
    Icon { x: 16; y: 14; width: 18; height: 18; name: c.about[0]; tint: c.cfg.color1 }
    T { id: head; x: 42; y: 14; text: c.about[1]; font.bold: true }
    T { id: sum; anchors.right: parent.right; anchors.rightMargin: 16; y: 14; text: c.kind === "edit" || c.kind === "new" ? "+" + c.plus + "  −" + c.minus : ""; opacity: 0.6 }
    // довгу адресу ріжемо посередині, щоб назву файлу було видно завжди
    T { x: head.x + head.width + 8; y: 14; width: sum.x - x - 12; text: c.kind === "move" ? "" : c.kind === "run" ? L.t("у теці ") + (c.it?.path === "." ? Ai.near(Ai.dir) : c.it?.path) : c.it?.path ?? ""; elide: Text.ElideMiddle; opacity: 0.8 }
    ListView {
        id: list
        visible: c.lines.length > 0
        x: 12; y: 42; width: c.width - 24; height: Math.max(22, Math.min(150, contentHeight)); clip: true; boundsBehavior: Flickable.StopAtBounds
        model: c.lines
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => list.contentY = Math.max(list.originY, Math.min(list.originY + Math.max(0, list.contentHeight - list.height), list.contentY - e.angleDelta.y * 0.6)) }
        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property string k: modelData[0]
            width: list.width; height: k === "~" ? 14 : body.contentHeight + 4
            color: k === "+" ? Qt.alpha(c.cfg.color1, 0.24) : k === "-" ? Theme.fade(0.1) : "transparent"
            T { visible: row.k !== "~"; width: 34; y: 2; horizontalAlignment: Text.AlignRight; text: row.modelData[1] || ""; font { family: "monospace"; pixelSize: 11 } opacity: 0.4 }
            T { x: 42; y: 2; text: row.k === "-" ? "−" : row.k === "~" ? "⋯" : row.k; font { family: "monospace"; pixelSize: 12; bold: true } }
            Text { id: body; x: 56; y: 2; width: row.width - 62; text: row.modelData[2]; textFormat: Text.PlainText; wrapMode: Text.WrapAnywhere; color: Theme.text; opacity: row.k === "+" || c.kind === "run" ? 1 : row.k === "-" ? 0.7 : 0.5; font { family: "monospace"; pixelSize: 12; strikeout: row.k === "-" } }
        }
    }
    T {
        id: note
        x: 16; y: 42 + (list.visible ? list.height + 6 : 0); width: c.width - 32; wrapMode: Text.Wrap; elide: Text.ElideNone; opacity: 0.65; font.pixelSize: 12
        text: (list.visible && list.contentHeight > list.height + 2 ? L.t("Гортай, щоб побачити все.") + " " : "") + (c.it?.danger ? c.kind !== "run" ? L.t("Це критична дія: дозвіл потрібен щоразу.") : L.t("Це небезпечна команда: після неї комп’ютер може вимкнутись або щось стертись. Про такі питаю щоразу.") : (c.about[2] ? c.about[2] + " " : "") + L.t("«Не питати знову» в цій розмові дозволить: ") + c.about[3] + ".")
    }
    Row {
        id: btns
        anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 10 } spacing: 8; enabled: !calm.running
        Btn { cfg: c.cfg; label: L.t("Не треба"); onClicked: c.answer(false, false) }
        Btn { visible: !c.it?.danger; cfg: c.cfg; label: L.t("Не питати знову"); onClicked: c.answer(true, true) }
        Btn { cfg: c.cfg; on: true; icon: "check"; label: L.t("Дозволити"); onClicked: c.answer(true, false) }
    }
}
