import QtQuick
import Quickshell.Widgets
import qs.qml.core

// «Фігури»: пласкі кольорові форми замість карток. Усі відтінки виведено з акценту
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property real hue: Math.max(0, accent.hslHue)
    readonly property real sat: accent.hslSaturation
    readonly property color main: Qt.hsla(hue, Math.min(0.85, sat), 0.76, 1)
    readonly property color pale: Qt.hsla((hue + 0.09) % 1, Math.min(0.8, sat), 0.88, 1)
    readonly property color side: Qt.hsla((hue + 0.86) % 1, Math.min(0.7, sat), 0.72, 1)
    readonly property color deep: Qt.hsla(hue, Math.min(0.4, sat), 0.17, 1)
    component Big: Text { color: v.deep; textFormat: Text.PlainText; font { family: Theme.display; weight: 800 } }
    Loader { anchors.fill: parent; sourceComponent: ({ clock: clock, date: date, weather: weather, ram: ram, load: load })[v.look] ?? null }

    // печиво: за годину повертається на одну пелюстку
    Component { id: clock; Item {
        WgBlob { anchors.fill: parent; fill: v.main; petals: 12; depth: 0.055; turn: v.s.now.getMinutes() / 60 * 30 }
        Big { anchors.horizontalCenter: parent.horizontalCenter; y: 32; text: Qt.formatTime(v.s.now, "HH"); font.pixelSize: 78 }
        Big { anchors.horizontalCenter: parent.horizontalCenter; y: 111; text: Qt.formatTime(v.s.now, "mm"); font.pixelSize: 78; opacity: 0.55 }
    } }
    Component { id: date; Item {
        WgBlob { anchors.fill: parent; fill: v.pale; petals: 4; depth: 0.13; turn: 45 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 48; color: v.deep; text: L.loc.toString(v.s.now, "dddd"); font { pixelSize: 15; bold: true } }
        Big { anchors.horizontalCenter: parent.horizontalCenter; y: 62; text: Qt.formatDate(v.s.now, "d"); font.pixelSize: 80 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 156; color: v.deep; opacity: 0.75; text: L.loc.toString(v.s.now, "MMMM"); font.pixelSize: 15 }
    } }
    Component { id: weather; Item {
        Rectangle { anchors.fill: parent; radius: height / 2; color: v.deep }
        WgBlob { x: 10; y: 10; width: 150; height: 150; fill: v.side; petals: 8; depth: 0.07 }
        SkyIcon { x: 43; y: 43; width: 84; height: 84; sky: v.s.sky; night: v.h.wx ? v.h.wx.current.is_day === 0 : false; tint: v.deep; running: v.live && v.visible && v.cfg.weatherAnim !== false }
        Big { x: 178; y: 34; color: v.pale; text: v.s.temp.replace("C", ""); font.pixelSize: 58 }
        T { x: 181; y: 108; width: 140; color: v.pale; opacity: 0.75; text: v.s.sky; font.pixelSize: 17 }
    } }
    // дванадцять пелюсток: скільки зафарбовано, стільки пам'яті зайнято
    Component { id: ram; Item {
        id: fl
        readonly property real full: v.s.ram * 12
        Repeater { model: 12
            Item { id: pt; required property int index; anchors.centerIn: parent; rotation: index * 30
                readonly property real part: Math.max(0, Math.min(1, fl.full - index))
                Rectangle { x: -21; y: -115; width: 42; height: 74; radius: 21; color: Qt.hsla(v.hue, Math.min(0.3, v.sat), 0.34, 1); antialiasing: true }
                Rectangle { x: -21; y: -115; width: 42; height: 74; radius: 21; antialiasing: true; color: v.s.ram > 0.9 ? "#ff8a80" : pt.index % 2 ? v.main : v.side; opacity: pt.part; Behavior on opacity { NumberAnimation { duration: 500 * Load.k } } } } }
        Rectangle { anchors.centerIn: parent; width: 122; height: 122; radius: 61; color: v.deep }
        Big { anchors.horizontalCenter: parent.horizontalCenter; y: 80; color: v.pale; text: Math.round(v.s.ram * 100) + "%"; font.pixelSize: 34 }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 126; color: v.pale; opacity: 0.75; text: v.s.ramText; font.pixelSize: 14 }
    } }
    // три різні фігури ростуть разом із навантаженням
    Component { id: load; Row {
        Repeater { model: [["cpu", 9, 0.08, v.main], ["gpu", 5, 0.1, v.pale], ["temp", 16, 0.04, v.side]]
            Item { id: one; required property var modelData; width: 140; height: 160
                readonly property real val: Math.min(1, v.h.value(modelData[0]))
                WgBlob { anchors.centerIn: parent; width: 138; height: 138; petals: one.modelData[1]; depth: one.modelData[2]; fill: one.val > 0.9 ? "#ff8a80" : one.modelData[3]; scale: 0.74 + 0.26 * one.val; Behavior on scale { NumberAnimation { duration: 700 * Load.k; easing.type: Load.back } } }
                Big { anchors.horizontalCenter: parent.horizontalCenter; y: 52; text: v.h.label(one.modelData[0]); font.pixelSize: 25 }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: 86; width: 88; horizontalAlignment: Text.AlignHCenter; color: v.deep; opacity: 0.75; text: one.modelData[0] === "temp" ? L.t("Нагрів") : WidgetKit.type(one.modelData[0]).name; font.pixelSize: 11 } } }
    } }
}
