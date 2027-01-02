import QtQuick
import Quickshell
import qs.qml.core
import "md.js" as Md

// одна репліка: своя праворуч у бульбашці, відповідь на всю ширину
Item {
    id: r
    property var cfg
    property var msg: ({})
    property bool last: false
    property bool live: false       // ще друкується
    property int edge: 0            // скільки щаблів на краю ще проступає
    readonly property var look: ({ link: String(cfg.color1), box: String(Qt.tint(Theme.bg, Theme.fade(0.12))) })
    readonly property var tones: { const l = []; for (let i = 0; i < edge; i++) l.push(String(Qt.tint(Theme.bg, Theme.fade(1 - (edge - i) / 7)))); return l }
    // щойно надіслане вистрибує знизу
    property bool arrive: false     // жива репліка: в'їжджає щоразу, як з'являється
    Component.onCompleted: if (mine && Ai.sending) hop.start()
    onVisibleChanged: if (arrive && visible) hop.start()
    transform: Translate { id: lift }
    ParallelAnimation {
        id: hop
        NumberAnimation { target: r; property: "opacity"; from: 0; to: 1; duration: 180 }
        NumberAnimation { target: lift; property: "y"; from: 22; to: 0; duration: 380; easing.type: Load.back; easing.overshoot: 1.4 }
    }
    signal again()
    signal undo()
    readonly property var did: msg.did ?? []
    readonly property var done: did.filter(d => d.id)       // те, що можна повернути
    readonly property var sentFiles: msg.files ?? []
    readonly property bool undone: done.length > 0 && done.every(d => d.back)
    function names(l) { return l.map(d => d.path).filter((x, i, all) => all.indexOf(x) === i).join(", ") }
    function tale() {
        const l = [], part = (name, k) => { const x = done.filter(d => k.indexOf(d.kind) >= 0); if (x.length) l.push(name + names(x)) }
        if (did.some(d => d.kind === "screen")) l.push(L.t("Дивився на екран"))
        const ran = did.filter(d => d.kind === "run"); if (ran.length) l.push(L.t("Виконано: ") + names(ran))
        const set = did.filter(d => d.kind === "setting"); if (set.length) l.push(L.t("Налаштував: ") + set.map(d => d.path).join(", "))
        for (const [kind, name] of [["click", L.t("Клацнув: ")], ["scroll", L.t("Прогорнув: ")], ["type", L.t("Надрукував: ")], ["keys", L.t("Натиснув: ")]]) { const x = did.filter(d => d.kind === kind); if (x.length) l.push(name + x.map(d => d.path).join(", ")) }
        if (undone) l.push(L.t("Повернуто, як було: ") + names(done))
        else { part(L.t("Змінено: "), ["edit", "new"]); part(L.t("Перенесено: "), ["move"]); part(L.t("Видалено: "), ["delete"]) }
        if (msg.stuck) l.push(L.t("Не все вдалось повернути: ці файли вже міняли після ШІ"))
        return l.join("\n")
    }
    readonly property bool mine: msg.role === "user"
    width: 602; height: visible ? (body.visible ? body.height : 0) + (sent.visible ? sent.height + 6 : 0) + (files.visible ? files.height + 6 : 0) + (foot.visible ? 30 : 0) : 0
    Rectangle {
        id: body
        visible: !r.mine || !!r.msg.content
        x: r.mine ? r.width - width : 0
        width: r.mine ? Math.min(460, ruler.implicitWidth + 30) : r.width
        height: r.mine ? text.contentHeight + 18 : (text.visible ? text.contentHeight + 4 : 0) + (bad.visible ? bad.height + (text.visible ? 8 : 0) : 0)
        radius: 18; color: r.mine ? Qt.alpha(r.cfg.color1, 0.26) : "transparent"
        Text { id: ruler; visible: false; text: r.mine ? r.msg.content : ""; textFormat: Text.PlainText; font.pixelSize: 14 }
        TextEdit {
            font.family: Theme.face
            id: text
            visible: !!r.msg.content
            x: r.mine ? 15 : 4; y: r.mine ? 9 : 2; width: r.mine ? parent.width - 28 : parent.width - 8
            readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; color: Theme.text; font.pixelSize: 14; selectionColor: r.cfg.color1; selectedTextColor: Theme.bg
            textFormat: r.mine ? TextEdit.PlainText : TextEdit.RichText
            text: { if (r.mine) return r.msg.content; const c = r.msg.content ?? "", h = Md.html(r.live ? Md.tidy(c) : c, r.look); return r.edge ? Md.fresh(h, r.tones) : h }
            onLinkActivated: l => { if (/^https?:\/\//.test(l)) Screens.run(["xdg-open", l]) }
        }
        Row {
            id: bad
            visible: !!r.msg.bad; x: 4; y: text.visible ? text.contentHeight + 12 : 2; spacing: 8
            Icon { width: 18; height: 18; name: "help"; tint: r.cfg.color1 }
            T { width: Math.min(implicitWidth, 560); text: r.msg.bad ?? ""; opacity: 0.75; wrapMode: Text.Wrap; elide: Text.ElideNone }
        }
    }
    Flow {
        id: sent
        visible: r.sentFiles.length > 0
        x: r.mine ? r.width - width : 0
        y: body.visible ? body.height + 6 : 0
        width: 460; spacing: 6
        layoutDirection: r.mine ? Qt.RightToLeft : Qt.LeftToRight
        Repeater {
            model: r.sentFiles
            Rectangle {
                required property var modelData
                width: 144; height: 44; radius: 15; color: Theme.fade(0.08)
                Image {
                    id: shot; visible: modelData.kind === "image" && status !== Image.Error; x: 5; y: 5; width: 34; height: 34; sourceSize { width: 136; height: 136 }
                    source: modelData.kind === "image" ? "file://" + modelData.path : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true
                }
                Icon {
                    visible: !shot.visible; x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18; name: "file"; tint: r.cfg.color1
                }
                T {
                    x: shot.visible ? 46 : 38; width: parent.width - x - 10
                    anchors.verticalCenter: parent.verticalCenter; text: modelData.name ?? ""; elide: Text.ElideMiddle; font.pixelSize: 12
                }
            }
        }
    }
    // що змінено у файлах, з поверненням назад
    Rectangle {
        id: files
        visible: r.did.length > 0; y: (body.visible ? body.height : 0) + (sent.visible ? sent.height + 6 : 0) + 4; width: r.width; height: Math.max(44, said.height + 20); radius: 16; color: Theme.fade(0.07)
        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; name: r.undone ? "restart" : "check"; tint: r.cfg.color1 }
        T { id: said; x: 42; anchors.verticalCenter: parent.verticalCenter; width: files.width - 56 - (ub.visible ? ub.width + 8 : 0); wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 8; text: r.did.length ? r.tale() : "" }
        Btn { id: ub; visible: r.done.length > 0 && !r.undone && !r.live; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } height: 32; cfg: r.cfg; label: L.t("Повернути"); onClicked: r.undo() }
    }
    Row {
        id: foot
        visible: !r.mine && r.last; y: (body.visible ? body.height : 0) + (sent.visible ? sent.height + 6 : 0) + 4 + (files.visible ? files.height + 6 : 0); spacing: 4
        opacity: visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 * Load.k } }
        Btn { visible: !!r.msg.content; height: 26; cfg: r.cfg; icon: copied.running ? "check" : "copy"; onClicked: { Quickshell.clipboardText = r.msg.content; copied.restart() } Timer { id: copied; interval: 1400 } }
        Btn { visible: !r.done.length; height: 26; cfg: r.cfg; icon: "restart"; onClicked: r.again() }
    }
}
