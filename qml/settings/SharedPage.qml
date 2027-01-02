import QtQuick
import Quickshell
import qs.qml.core
import qs.qml.widgets

// «Спільнота»: усе живе на сайті, тут двері до нього, код, вигляд, який щойно вибрали, і все взяте раніше
Flickable {
    id: p
    property var cfg
    property size desk
    signal changed(string key, var value)
    readonly property var l: Shared.found
    readonly property var list: Shared.kept.filter(x => x.id !== l?.id)
    readonly property string sign: Qt.md5(WidgetSets.sign(cfg.widgets) + cfg.color1 + cfg.background + cfg.textColor)
    // вигляд, що зараз стоїть: ті самі кольори й ті самі віджети
    function worn(o) { return sign === cfg.lookWorn && sign === Qt.md5(WidgetSets.sign(Shared.widgets(o.desk)) + "#" + o.c[0] + "#f2" + o.c[1] + "#" + o.c[2]) }
    function put(o) { Shared.take(o, cfg.wallpaperDir || Thumbs.walls) }
    function share() { Shared.pack(cfg, L.t("Мій вигляд"), "", desk) }
    onLChanged: if (l) contentY = 0
    clip: true; boundsBehavior: Flickable.StopAtBounds; contentHeight: all.height + 14
    Connections { target: Shared; function onPacked(code) { p.changed("_link", Shared.site + "#new=" + code) } }

    Column {
        id: all
        width: 808; spacing: 14
        Rectangle {
            width: 808; height: 168; radius: 24; color: Theme.fade(0.055)
            T { x: 26; y: 24; font { pixelSize: 19; bold: true } text: L.t("Присети спільноти") }
            T { x: 26; y: 54; width: 740; opacity: 0.65; wrapMode: Text.Wrap; text: L.t("На сайті вибери присет і натисни «Встановити»: він прийде сюди й тут лишиться. Там же можна опублікувати свій, увійшовши через GitHub") }
            Row {
                x: 26; y: 110; spacing: 8
                Btn { cfg: p.cfg; on: true; icon: "globe"; label: Shared.tab ? L.t("Показати сайт") : L.t("Відкрити сайт"); onClicked: p.changed("_site", true) }
                Btn { cfg: p.cfg; icon: "share"; label: L.t("Опублікувати мій присет"); onClicked: p.share() }
                Btn { cfg: p.cfg; icon: "clip"; label: L.t("Вставити код"); onClicked: Shared.paste() }
                Btn { visible: p.cfg.lookBefore !== null; cfg: p.cfg; icon: "back"; label: L.t("Повернути мій"); onClicked: p.changed("_lookBack", 0) }
            }
        }
        T { x: 26; width: 756; wrapMode: Text.Wrap; visible: text !== ""; opacity: 0.75
            text: Shared.bad === "code" ? L.t("У буфері нема коду вигляду. Спершу скопіюй його") : Shared.bad === "gone" ? L.t("Цього вигляду на сайті вже нема") : Shared.bad === "off" ? L.t("Немає зв’язку із сайтом. Спробуй ще раз") : Shared.bad === "wall" ? L.t("Не вдалося завантажити. Перевір інтернет") : Shared.busy === "look" ? L.t("Завантажую…")
                : p.l || p.list.length ? "" : L.t("У код ідуть кольори, віджети й екран блокування. Нотатки, фото й твої картинки лишаються в тебе") }

        // ── щойно вибраний: ставимо лише після згоди ──
        Rectangle {
            width: 808; height: 300; radius: 24; color: Theme.fade(0.055); visible: p.l !== null
            opacity: visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 * Load.k } }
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
                Btn { cfg: p.cfg; on: !Shared.busy; icon: "check"; label: Shared.busy === "wall" ? L.t("Завантажую…") + (Shared.pct ? " " + Shared.pct + "%" : "") : L.t("Застосувати"); onClicked: p.put(p.l) }
                Btn { cfg: p.cfg; label: L.t("Не треба"); onClicked: p.l.id ? Shared.drop(p.l.id) : Shared.found = null } }
        }

        // ── взяті раніше: клац по картці, і вигляд знову на столі ──
        T { x: 4; visible: p.list.length > 0; text: L.t("Твої присети зі спільноти"); font { pixelSize: 15; bold: true } }
        Grid {
            columns: 3; spacing: 14
            Repeater { model: ScriptModel { values: p.list.map(x => x.id) } delegate: SharedCard { required property string modelData; live: Shared.kept.find(x => x.id === modelData) ?? null; page: p } }
        }
    }
}
