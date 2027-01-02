import QtQuick
import qs.qml.core

// вивід власного скрипта: терміналом або рядками стану
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1

    // прев'ю в каталозі не має id: там лише зразок, нічого не виконується
    readonly property bool real: !!d?.id
    readonly property string script: d?.text || WidgetKit.scripts[0][1]
    readonly property int every: d?.every ?? 30
    readonly property bool on: real && live && !s?.locked
    property var job: null
    property bool counted: false
    function count(yes) { if (job && yes !== counted) { counted = yes; job.users += yes ? 1 : -1 } }
    function release() { count(false); Consoles.give(job); job = null }
    function bind() {
        if (!real) { release(); return }
        const next = Consoles.take(script, every)
        if (next === job) { Consoles.give(next); return }
        release(); job = next; count(on)
    }
    property bool up: false
    Component.onCompleted: { up = true; bind() }
    Component.onDestruction: release()
    onScriptChanged: if (up) bind()
    onEveryChanged: if (up) bind()
    onRealChanged: if (up) bind()
    onOnChanged: count(on)

    readonly property string title: { const m = /^#(?!!)[ \t]*(.+)/.exec(script); return m ? m[1].trim() : L.t("Консоль") }
    readonly property bool done: !real || job?.done === true
    readonly property bool failed: real && done && job.code !== 0
    readonly property string out: {
        if (!real) return "sshd: active\n" + L.t("порт 22") + ": open\n" + L.t("підключень") + ": 1"
        if (!done) return L.t("Виконується…")
        const late = job.code === 124 ? (job.out ? "\n" : "") + L.t("Скрипт довше 20 с, зупинено") : ""
        return job.out + late || (job.code ? L.t("Помилка, код ") + job.code : L.t("Порожньо"))
    }
    function tone(value) {
        if (/^(inactive|failed|dead|offline|down|closed|disabled|error|unknown|no$)/i.test(value)) return "#ff6b61"
        return /^(active|running|ok$|online|up$|open|enabled|listening|yes$)/i.test(value) ? "#4cd964" : ""
    }
    readonly property var rows: out.split("\n").filter(l => l.trim()).slice(0, 40).map(l => {
        const m = /^([^:]{1,40}):[ \t]+(.*)$/.exec(l)
        return m ? { name: m[1], value: m[2].trim() } : { name: l, value: "" }
    })

    Item {
        id: head
        x: 18; y: 13; width: parent.width - 36; height: 18
        Rectangle {
            y: 5; width: 8; height: 8; radius: 4; color: v.failed ? "#ff6b61" : v.accent
            opacity: v.job?.busy ? 0.35 : 1; Behavior on opacity { NumberAnimation { duration: 200 * Load.k } }
        }
        T { x: 16; width: parent.width - 16 - stamp.width - 8; text: v.title; color: v.accent; font { family: "monospace"; pixelSize: 13; bold: true } }
        T { id: stamp; anchors.right: parent.right; y: 2; opacity: 0.45; text: v.real && v.job?.at ? Qt.formatTime(new Date(v.job.at), "hh:mm:ss") : ""; font { family: "monospace"; pixelSize: 11 } }
    }
    // термінал: коли не влазить, видно кінець
    Item {
        visible: v.look !== "status"
        x: 18; y: 38; width: parent.width - 36; height: parent.height - 50; clip: true
        T {
            width: parent.width; y: Math.min(0, parent.height - height); text: v.out; elide: Text.ElideNone; wrapMode: Text.WrapAnywhere
            font { family: "monospace"; pixelSize: 12 }
        }
    }
    Column {
        visible: v.look === "status"
        x: 18; y: 42; width: parent.width - 36; height: parent.height - 52; spacing: 6; clip: true
        Repeater {
            model: v.look === "status" ? v.rows : []
            Item {
                id: row
                required property var modelData
                readonly property string tone: v.tone(modelData.value)
                width: parent.width; height: 18
                Rectangle { y: 5; width: 8; height: 8; radius: 4; color: row.tone || Theme.fade(0.25) }
                T { x: 16; width: parent.width - 16 - (value.text ? value.width + 8 : 0); text: row.modelData.name }
                T { id: value; anchors.right: parent.right; width: Math.min(implicitWidth, parent.width * 0.6); text: row.modelData.value; color: row.tone || Theme.text; font.bold: true }
            }
        }
    }
    MouseArea { anchors.fill: parent; enabled: v.real; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); v.job?.run() } }
}
