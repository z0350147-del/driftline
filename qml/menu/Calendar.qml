import QtQuick
import qs.qml.core
Row {
    id: cal
    property var cfg
    property var s
    property int month: 0
    property date picked: s.now
    readonly property var uk: L.loc
    readonly property date first: new Date(s.now.getFullYear(), s.now.getMonth() + month, 1)
    readonly property int diff: Math.round((new Date(picked.toDateString()) - new Date(s.now.toDateString())) / 86400000)
    spacing: 10
    onVisibleChanged: if (visible) { month = 0; picked = s.now; if (Date.now() - s.agenda.fresh > 120000) s.agenda.sync() }
    function week(d) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7)
        return 1 + Math.round(((t - new Date(t.getFullYear(), 0, 4)) / 86400000 - 3 + (new Date(t.getFullYear(), 0, 4).getDay() + 6) % 7) / 7)
    }

    readonly property bool typing: input.activeFocus
    readonly property var today: s.agenda.items && s.agenda.on(picked)

    Rectangle {
        width: 260; height: 300; radius: 24; color: cal.cfg.color1; clip: true
        T { x: 20; y: 6; color: Theme.bg; text: cal.picked.getDate(); font { pixelSize: 58; bold: true } }
        Column {
            anchors.right: parent.right; anchors.rightMargin: 20; y: 20
            T { anchors.right: parent.right; color: Theme.bg; text: cal.uk.toString(cal.picked, "dddd"); font { pixelSize: 15; bold: true } }
            T { anchors.right: parent.right; color: Theme.bg; text: cal.uk.toString(cal.picked, "MMMM yyyy"); font.pixelSize: 12 }
            T { anchors.right: parent.right; color: Theme.bg; opacity: 0.7; font.pixelSize: 11; text: cal.diff === 0 ? L.t("Сьогодні, тиждень ") + cal.week(cal.picked) : cal.diff > 0 ? L.t("Через ") + cal.diff + L.t(" дн.") : -cal.diff + L.t(" дн. тому") }
        }
        T { x: 20; y: 92; width: 220; visible: cal.today.length === 0; color: Theme.bg; opacity: 0.65; wrapMode: Text.Wrap; text: L.t("Справ немає. Напиши «14:30 дзвінок», і острів нагадає вчасно") }
        ListView {
            x: 10; y: 84; width: 240; height: 160; clip: true; spacing: 4; model: cal.today
            delegate: Rectangle {
                id: job
                required property var modelData
                width: 240; height: 36; radius: 12; color: Qt.alpha(Theme.bg, jm.containsMouse || jx.containsMouse ? 0.2 : 0.12)
                Rectangle {
                    x: 10; y: 10; width: 16; height: 16; radius: 8; color: job.modelData.done ? Theme.bg : "transparent"
                    border { width: 2; color: Theme.bg }
                }
                T { id: jt; x: 34; anchors.verticalCenter: parent.verticalCenter; color: Theme.bg; text: job.modelData.time; visible: text !== ""; font.bold: true }
                T {
                    x: jt.visible ? 40 + jt.width : 34; width: 226 - x - (cal.s.agenda.mayRemove(job.modelData) ? 18 : 0); anchors.verticalCenter: parent.verticalCenter; color: Theme.bg
                    text: job.modelData.text; maximumLineCount: 1; font.strikeout: job.modelData.done; opacity: job.modelData.done ? 0.55 : 1
                }
                MouseArea { id: jm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); cal.s.agenda.toggle(job.modelData.id) } }
                T {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    visible: (jm.containsMouse || jx.containsMouse) && cal.s.agenda.mayRemove(job.modelData); text: "×"; color: Theme.bg; font { pixelSize: 17; bold: true }
                    MouseArea { id: jx; anchors.fill: parent; anchors.margins: -9; hoverEnabled: true; onClicked: { Sfx.pick(); cal.s.agenda.remove(job.modelData.id) } }
                }
            }
        }
        Rectangle {
            x: 10; y: 252; width: 240; height: 38; radius: 19; color: Qt.alpha(Theme.bg, input.activeFocus ? 0.24 : 0.14)
            TextInput {
                font.family: Theme.face
                KeySound {}
                id: input
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.bg; font.pixelSize: 13; maximumLength: 120
                onAccepted: { cal.s.agenda.add(cal.picked, text); text = "" }
                T { visible: !input.text; anchors.verticalCenter: parent.verticalCenter; color: Theme.bg; opacity: 0.6; text: L.t("+ 14:30 дзвінок") }
            }
        }
    }
    Card {
        cfg: cal.cfg; width: 610; height: 300
        T { x: 20; y: 14; text: cal.uk.standaloneMonthName(cal.first.getMonth()) + " " + cal.first.getFullYear(); font { pixelSize: 18; bold: true } }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 12; y: 10; spacing: 6
            Repeater {
                model: [["‹", -1], [L.t("Сьогодні"), 0], ["›", 1]]
                Rectangle {
                    required property var modelData
                    width: modelData[1] ? 34 : 90; height: 30; radius: 15; color: Theme.fade(m.containsMouse ? 0.18 : 0.08)
                    T { anchors.centerIn: parent; text: parent.modelData[0] }
                    MouseArea {
                        id: m; anchors.fill: parent; hoverEnabled: true
                        onClicked: { Sfx.pick(); if (parent.modelData[1]) cal.month += parent.modelData[1]; else { cal.month = 0; cal.picked = cal.s.now } }
                    }
                }
            }
        }
        Row {
            x: 46; y: 52
            Repeater {
                model: [L.t("Пн"), L.t("Вт"), L.t("Ср"), L.t("Чт"), L.t("Пт"), L.t("Сб"), L.t("Нд")]
                T { required property string modelData; width: 78; horizontalAlignment: Text.AlignHCenter; text: modelData; opacity: 0.55 }
            }
        }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property date day: new Date(cal.first.getFullYear(), cal.first.getMonth(), index - (cal.first.getDay() + 6) % 7 + 1)
                readonly property bool today: day.toDateString() === cal.s.now.toDateString()
                readonly property bool sel: day.toDateString() === cal.picked.toDateString()
                x: 46 + index % 7 * 78; y: 76 + Math.floor(index / 7) * 36; width: 78; height: 36
                transform: Appear { from: 16; delay: (index % 7) * 25 + Math.floor(index / 7) * 40; key: cal.month + (cal.visible ? 1000 : 2000) }
                T { x: -34; anchors.verticalCenter: parent.verticalCenter; visible: cal.cfg.weekNumbers && parent.index % 7 === 0; text: cal.week(parent.day); font.pixelSize: 11; opacity: 0.4 }
                Rectangle {
                    anchors.centerIn: parent; width: 52; height: 32; radius: 16
                    color: parent.today ? cal.cfg.color1 : Theme.fade(dm.containsMouse ? 0.12 : 0)
                    border { width: parent.sel && !parent.today ? 2 : 0; color: cal.cfg.color1 }
                    scale: dm.pressed ? 0.85 : 1
                    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                    Behavior on scale { NumberAnimation { duration: 160 * Load.k; easing.type: Load.back } }
                }
                T { anchors.centerIn: parent; text: parent.day.getDate(); color: parent.today ? Theme.bg : cal.cfg.weekends && parent.index % 7 > 4 ? cal.cfg.color1 : Theme.text; opacity: parent.day.getMonth() === cal.first.getMonth() ? 1 : 0.3 }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 28; width: 5; height: 5; radius: 2.5
                    visible: cal.s.agenda.items.some(i => !i.done && i.day === cal.s.agenda.key(parent.day))
                    color: parent.today ? Theme.bg : cal.cfg.color1
                }
                MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); cal.picked = parent.day } }
            }
        }
    }
}
