import QtQuick
import qs.qml.core

// «Спільнота»: усе живе на сайті, тут двері до нього, код і вигляд, який щойно вибрали
Item {
    id: p
    property var cfg
    property size desk
    signal changed(string key, var value)
    readonly property var l: Shared.found
    function share() { Shared.pack(cfg, L.t("Мій вигляд"), "", desk) }
    Connections {
        target: Shared
        function onReady(look) { Shared.found = null; p.changed("_lookWear", look) }
        function onPacked(code) { p.changed("_link", Shared.site + "#new=" + code) }
    }

    Rectangle {
        id: card
        width: 808; height: 168; radius: 24; color: Theme.fade(0.055)
        T { x: 26; y: 24; font { pixelSize: 19; bold: true } text: L.t("Присети спільноти") }
        T { x: 26; y: 54; width: 740; opacity: 0.65; wrapMode: Text.Wrap; text: L.t("На сайті вибери присет і натисни «Поставити собі»: він прийде сюди. Там же можна опублікувати свій, увійшовши через GitHub") }
        Row {
            x: 26; y: 110; spacing: 8
            Btn { cfg: p.cfg; on: true; icon: "globe"; label: L.t("Відкрити сайт"); onClicked: p.changed("_link", Shared.site) }
            Btn { cfg: p.cfg; icon: "share"; label: L.t("Опублікувати мій присет"); onClicked: p.share() }
            Btn { cfg: p.cfg; icon: "clip"; label: L.t("Вставити код"); onClicked: Shared.paste() }
            Btn { visible: p.cfg.lookBefore !== null; cfg: p.cfg; icon: "back"; label: L.t("Повернути мій"); onClicked: p.changed("_lookBack", 0) }
        }
    }
    T { x: 26; y: 184; width: 756; wrapMode: Text.Wrap; visible: text !== ""; opacity: 0.75
        text: Shared.bad === "code" ? L.t("У буфері нема коду вигляду. Спершу скопіюй його") : Shared.bad === "gone" ? L.t("Цього вигляду на сайті вже нема") : Shared.bad === "off" ? L.t("Немає зв’язку із сайтом. Спробуй ще раз") : Shared.bad === "wall" ? L.t("Не вдалося завантажити. Перевір інтернет") : Shared.busy === "look" ? L.t("Завантажую…")
            : p.l ? "" : L.t("У код ідуть кольори, віджети й екран блокування. Нотатки, фото й твої картинки лишаються в тебе") }

    // ── вибраний вигляд: ставимо лише після згоди ──
    Rectangle {
        y: Shared.bad ? 220 : 184; width: 808; height: 300; radius: 24; color: Theme.fade(0.055); visible: p.l !== null
        LookMini { x: 16; y: 16; width: 476; height: 268; look: p.l }
        Column {
            x: 516; y: 26; width: 270; spacing: 8
            T { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: p.l?.name ?? ""; font { pixelSize: 20; bold: true } }
            T { width: parent.width; elide: Text.ElideRight; opacity: 0.65; text: p.l?.by ? L.t("від ") + p.l.by : L.t("без імені") }
            T { width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 12; opacity: 0.65; text: L.t("Віджетів: ") + (p.l?.desk.length ?? 0) + (p.l?.lock ? L.t(", є й екран блокування") : "") }
            T { visible: !!p.l?.file; width: parent.width; elide: Text.ElideMiddle; font.pixelSize: 12; opacity: 0.65; text: L.t("Шпалера: ") + (p.l?.file ?? "") }
            Row { visible: (p.l?.likes ?? 0) > 0; spacing: 14
                Row { spacing: 6; Icon { width: 16; height: 16; name: "heart"; tint: p.cfg.color1 } T { text: p.l?.likes ?? 0; font.bold: true } } }
        }
        Row { x: 516; y: 238; spacing: 8
            Btn { cfg: p.cfg; on: !Shared.busy; icon: "check"; label: Shared.busy === "wall" ? L.t("Завантажую…") : L.t("Застосувати"); onClicked: Shared.take(p.l, p.cfg.wallpaperDir || Thumbs.walls) }
            Btn { cfg: p.cfg; label: L.t("Не треба"); onClicked: Shared.found = null } }
    }
}
