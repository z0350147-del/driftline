import QtQuick
import qs.qml.core
import qs.qml.menu

// підключення Google (таємна адреса iCal) та CalDAV
Item {
    id: cs
    property var cfg
    readonly property var a: CalKit.agenda
    // свої копії: під час закриття сторінки cfg зникає раніше за кнопки
    readonly property color hue: cfg?.color1 ?? "#000000"
    readonly property var skin: ({ color1: hue })
    property bool google: true
    property bool adding: false
    readonly property bool form: adding || !a?.accounts.length
    readonly property real tall: col.height + 36
    width: 808; height: tall
    readonly property var words: ({ auth: L.t("Логін або пароль не підійшов. Потрібен пароль для програм, а не звичайний"), net: L.t("Сервер не відповідає"), http: L.t("Потрібна адреса з https://"), none: L.t("Календарів за цією адресою немає"), bad: L.t("Це не схоже на адресу календаря") })
    function go() {
        if (!a || a.busy || !url.text.trim() || (!google && (!user.text.trim() || !pass.text))) return
        a.connect(google ? "ics" : "dav", url.text, user.text, pass.text)
    }
    Connections { target: cs.a; function onJoined() { url.text = ""; user.text = ""; pass.text = ""; cs.adding = false } }

    component Field: Rectangle {
        id: f
        property alias text: inp.text
        property string hint
        property bool secret: false
        height: 46; radius: 16; color: Theme.fade(inp.activeFocus ? 0.12 : 0.07); border { width: inp.activeFocus ? 2 : 0; color: cs.hue }
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: inp.forceActiveFocus() }
        TextInput {
            font.family: Theme.face
            KeySound {}
            id: inp
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 } verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
            color: Theme.text; font.pixelSize: 14; echoMode: f.secret ? TextInput.Password : TextInput.Normal
            onAccepted: cs.go()
            T { visible: !inp.text; anchors.verticalCenter: parent.verticalCenter; text: f.hint; opacity: 0.4; font.pixelSize: 14 }
        }
    }

    Column {
        id: col
        x: 20; y: 18; width: 768; spacing: 12
        Repeater {
            model: cs.a?.accounts ?? []
            Item {
                id: acc
                required property var modelData
                readonly property string trouble: cs.a?.bad?.[modelData.id] ?? ""
                width: 768; height: 44
                Rectangle { width: 44; height: 44; radius: 15; color: Qt.alpha(cs.hue, 0.2); Icon { anchors.centerIn: parent; name: "calendar"; tint: cs.hue } }
                T { x: 58; y: 3; width: 480; text: acc.modelData.name; font { pixelSize: 15; bold: true } }
                T { x: 58; y: 24; width: 480; font.pixelSize: 12; opacity: acc.trouble ? 1 : 0.6; color: acc.trouble ? "#ff6b61" : Theme.text
                    text: acc.trouble ? cs.words[acc.trouble] : acc.modelData.kind === "ics" ? L.t("Лише читання") : acc.modelData.write ? L.t("CalDAV: нові справи йдуть і туди") : L.t("CalDAV, лише читання") }
                Btn { anchors { right: parent.right; verticalCenter: parent.verticalCenter } cfg: cs.skin; label: L.t("Від’єднати"); onClicked: cs.a.leave(acc.modelData.id) }
            }
        }
        Row {
            visible: !cs.form; spacing: 10
            Btn { cfg: cs.skin; icon: "restart"; label: cs.a?.busy ? L.t("Оновлюю…") : L.t("Оновити зараз"); onClicked: cs.a.sync() }
            Btn { cfg: cs.skin; label: L.t("Додати ще"); onClicked: cs.adding = true }
        }
        Item {
            visible: cs.form; width: 768; height: 42
            Segment { cfg: cs.skin; value: cs.google; onPicked: v => cs.google = v; model: [["Google", true], ["CalDAV", false]] }
            Btn { visible: cs.adding; anchors { right: parent.right; verticalCenter: parent.verticalCenter } cfg: cs.skin; label: L.t("Скасувати"); onClicked: { cs.adding = false; if (cs.a) cs.a.error = "" } }
        }
        T {
            visible: cs.form; width: 768; wrapMode: Text.Wrap; lineHeight: 1.25; opacity: 0.65
            text: cs.google ? L.t("У Google Календарі на комп’ютері: Налаштування, потрібний календар, «Інтеграція календаря», скопіюй «Таємна адреса у форматі iCal». Події читаються звідти, а нові справи лишаються тут.")
                : L.t("Для iCloud, Nextcloud, Fastmail та інших. Потрібен пароль для програм із налаштувань акаунта. Нові справи з’являться і на телефоні.")
        }
        Field { id: url; visible: cs.form; width: 768; secret: cs.google; hint: cs.google ? "https://calendar.google.com/calendar/ical/…/basic.ics" : "https://caldav.icloud.com" }
        Row {
            visible: cs.form && !cs.google; spacing: 12
            Field { id: user; width: 378; hint: L.t("Логін або пошта") }
            Field { id: pass; width: 378; secret: true; hint: L.t("Пароль для програм") }
        }
        Row {
            visible: cs.form; spacing: 14
            Btn { cfg: cs.skin; on: true; label: cs.a?.busy ? L.t("Перевіряю…") : L.t("Підключити"); onClicked: cs.go() }
            T { anchors.verticalCenter: parent.verticalCenter; visible: !!cs.a?.error; color: "#ff6b61"; text: cs.words[cs.a?.error] ?? "" }
        }
    }
}
