import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// скільки днів лишилось до дати
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    // «31.12 Новий рік» або «2027-05-20 Відпустка»; порожньо: до Нового року
    readonly property var goal: {
        const now = new Date(s.now.getFullYear(), s.now.getMonth(), s.now.getDate()), t = (d?.text ?? "").trim()
        const iso = t.match(/^(\d{4})-(\d{1,2})-(\d{1,2})\s*(.*)$/), dot = t.match(/^(\d{1,2})\.(\d{1,2})(?:\.(\d{4}))?\s*(.*)$/)
        let at = new Date(now.getFullYear() + 1, 0, 1), name = t || L.t("Новий рік")
        if (iso) { at = new Date(+iso[1], iso[2] - 1, +iso[3]); name = iso[4] }
        else if (dot) { at = new Date(dot[3] ? +dot[3] : now.getFullYear(), dot[2] - 1, +dot[1]); name = dot[4]; if (!dot[3] && at < now) at = new Date(now.getFullYear() + 1, dot[2] - 1, +dot[1]) }
        return { days: Math.max(0, Math.round((at - now) / 86400000)), name: name || uk.toString(at, "d MMMM"), date: uk.toString(at, "d MMMM yyyy") }
    }
    readonly property real near: 1 - Math.min(365, goal.days) / 365
    readonly property string word: L.t("лишилось днів")
    WgChip { visible: v.look === "chip"; title: v.goal.name; sub: v.goal.date
        WgRing { anchors.fill: parent; thick: 5; tint: v.accent; value: v.near }
        T { anchors.centerIn: parent; text: v.goal.days; font { family: Theme.display; pixelSize: v.goal.days > 99 ? 13 : 17; weight: 700 } } }
    Item {
        visible: v.look === "days"; anchors.fill: parent
        T { x: 12; y: 22; width: 196; horizontalAlignment: Text.AlignHCenter; text: v.goal.name; opacity: 0.7; font.pixelSize: 15 }
        WgRoll { anchors.horizontalCenter: parent.horizontalCenter; y: 42; text: String(v.goal.days); size: 84; color: v.accent }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 152; text: v.word; font { pixelSize: 17; bold: true } }
    }
    Item {
        visible: v.look === "ring"; anchors.fill: parent
        WgRing { anchors.fill: parent; inset: 12; tint: v.accent; value: v.near }
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; text: v.goal.days; font { pixelSize: 42; bold: true } }
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: 24; width: 112; horizontalAlignment: Text.AlignHCenter; text: v.goal.name; opacity: 0.65; font.pixelSize: 12 }
    }
    Item {
        visible: v.look === "bar"; anchors.fill: parent
        T { x: 22; y: 16; width: 210; text: v.goal.name; font { pixelSize: 17; bold: true } }
        T { x: 22; y: 42; text: v.goal.date; opacity: 0.6; font.pixelSize: 12 }
        T { anchors.right: parent.right; anchors.rightMargin: 22; y: 12; text: v.goal.days; color: v.accent; font { pixelSize: 34; bold: true } }
        WgBar { x: 22; y: 78; width: 296; tint: v.accent; value: v.near; live: v.live }
    }
}
