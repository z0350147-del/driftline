import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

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
    readonly property var x_: h.wx
    readonly property bool dark: x_ ? x_.current.is_day === 0 : false
    readonly property bool play: live && visible && cfg.weatherAnim !== false && !Screens.hidden
    function name(k) { return k === 0 ? L.t("Ясно") : k < 4 ? L.t("Хмарно") : k < 50 ? L.t("Туман") : k < 70 ? L.t("Дощ") : k < 80 ? L.t("Сніг") : k < 85 ? L.t("Злива") : k < 87 ? L.t("Снігопад") : k < 95 ? L.t("Дощ") : L.t("Гроза") }
    Item { visible: v.look === "now"; anchors.fill: parent
        SkyIcon { x: 24; y: 27; width: 96; height: 96; sky: v.s.sky; night: v.dark; tint: v.accent; running: v.play && v.look === "now" }
        T { x: 138; y: 20; text: v.s.temp.replace("C", ""); font { pixelSize: 52; bold: true } }
        T { x: 140; y: 84; width: 146; text: v.s.sky; font.pixelSize: 15 }
        T { x: 140; y: 105; width: 146; text: v.x_ ? L.t("Відчувається ") + Math.round(v.x_.current.apparent_temperature) + "°" : ""; opacity: 0.6; font.pixelSize: 12 } }
    Item { visible: v.look === "big"; anchors.fill: parent
        SkyIcon { x: 0; y: 14; width: 190; height: 190; sky: v.s.sky; night: v.dark; tint: v.accent; running: v.play && v.look === "big" }
        T { x: 220; y: 0; text: v.s.temp.replace("C", ""); font { family: Theme.display; pixelSize: 130; weight: 800 } }
        T { x: 226; y: 162; width: 470; text: v.s.sky; font { family: Theme.display; pixelSize: 32; weight: 500 } }
        T { x: 226; y: 208; width: 470; text: v.x_ ? L.t("Відчувається ") + Math.round(v.x_.current.apparent_temperature) + "°" : L.t(v.cfg.city); opacity: 0.75; font.pixelSize: 19 } }
    WgChip { visible: v.look === "chip"; title: v.s.temp.replace("C", "") + " " + v.s.sky; sub: v.x_ ? L.t("Відчувається ") + Math.round(v.x_.current.apparent_temperature) + "°" : L.t(v.cfg.city)
        SkyIcon { anchors.fill: parent; sky: v.s.sky; night: v.dark; tint: v.accent; running: v.play && v.look === "chip" } }
    Item { visible: v.look === "hours"; anchors.fill: parent
        T { x: 22; y: 12; text: L.t(v.cfg.city); font.bold: true } T { anchors.right: parent.right; anchors.rightMargin: 22; y: 12; text: v.s.temp.replace("C", "") + " " + v.s.sky; opacity: 0.65 }
        Row { x: 14; y: 42; Repeater { model: v.look === "hours" && v.x_ ? 7 : 0
            Column { id: wh; required property int index; width: 56; spacing: 6; transform: Appear { delay: wh.index * 60 }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: wh.index ? v.x_.hourly.time[wh.index].slice(11) : L.t("Зараз"); font.pixelSize: 11; opacity: 0.6 }
                SkyIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 32; height: 32; tint: v.accent; running: v.play; sky: v.name(v.x_.hourly.weather_code[wh.index]); night: v.x_.hourly.is_day[wh.index] === 0 }
                T { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 4; text: Math.round(v.x_.hourly.temperature_2m[wh.index]) + "°"; font { pixelSize: 16; bold: true } } } } } }
    Column { visible: v.look === "days"; x: 20; y: 16; spacing: 4
        Repeater { model: v.look === "days" && v.x_ ? 5 : 0
            Item { id: wd; required property int index; width: 260; height: 36; transform: Appear { side: true; from: 40; delay: wd.index * 70 }
                T { anchors.verticalCenter: parent.verticalCenter; width: 96; font.bold: wd.index === 0; text: wd.index === 0 ? L.t("Сьогодні") : v.cap(v.uk.toString(new Date(v.x_.daily.time[wd.index] + "T12:00"), "dddd")) }
                SkyIcon { x: 104; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; tint: v.accent; running: v.play; sky: v.name(v.x_.daily.weather_code[wd.index]) }
                T { x: 146; anchors.verticalCenter: parent.verticalCenter; text: v.x_.daily.precipitation_probability_max[wd.index] + "%"; opacity: 0.5; font.pixelSize: 11 }
                T { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Math.round(v.x_.daily.temperature_2m_max[wd.index]) + "° / " + Math.round(v.x_.daily.temperature_2m_min[wd.index]) + "°"; font.bold: true } } } }
}
