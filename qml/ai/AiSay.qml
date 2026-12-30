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
    Component.onCompleted: if (mine && Ai.sending) hop.start()
    transform: Translate { id: lift }
    ParallelAnimation {
        id: hop
        NumberAnimation { target: r; property: "opacity"; from: 0; to: 1; duration: 180 }
        NumberAnimation { target: lift; property: "y"; from: 22; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
    }
    signal again()
    readonly property bool mine: msg.role === "user"
    width: 602; height: visible ? body.height + (foot.visible ? 30 : 0) : 0
    Rectangle {
        id: body
        x: r.mine ? r.width - width : 0
        width: r.mine ? Math.min(460, ruler.implicitWidth + 30) : r.width
        height: r.mine ? text.contentHeight + 18 : (text.visible ? text.contentHeight + 4 : 0) + (bad.visible ? bad.height + (text.visible ? 8 : 0) : 0)
        radius: 18; color: r.mine ? Qt.alpha(r.cfg.color1, 0.26) : "transparent"
        Text { id: ruler; visible: false; text: r.mine ? r.msg.content : ""; textFormat: Text.PlainText; font.pixelSize: 14 }
        TextEdit {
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
    Row {
        id: foot
        visible: !r.mine && r.last; y: body.height + 4; spacing: 4
        opacity: visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 } }
        Btn { visible: !!r.msg.content; height: 26; cfg: r.cfg; icon: copied.running ? "check" : "copy"; onClicked: { Quickshell.clipboardText = r.msg.content; copied.restart() } Timer { id: copied; interval: 1400 } }
        Btn { height: 26; cfg: r.cfg; icon: "restart"; onClicked: r.again() }
    }
}
