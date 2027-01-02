import QtQuick
import qs.qml.core

// погода: колір картки міняється разом із небом
Ios {
    id: v
    readonly property var wx: h.wx
    readonly property bool dark: wx ? wx.current.is_day === 0 : false
    readonly property bool play: live && visible && cfg.weatherAnim !== false && !Screens.hidden
    readonly property int code: wx?.current?.weather_code ?? 3
    tint: dark ? code < 4 ? ["#0b1434", "#31457d"] : ["#151c2e", "#3b465e"] : code === 0 ? ["#2f7fd6", "#7cbcf2"] : code < 4 ? ["#4a7fb5", "#93b8d8"] : code >= 70 && code < 80 || code === 85 || code === 86 ? ["#56789d", "#9db6cf"] : ["#40536a", "#75899f"]
    function name(k) { return k === 0 ? L.t("Ясно") : k < 4 ? L.t("Хмарно") : k < 50 ? L.t("Туман") : k < 70 ? L.t("Дощ") : k < 80 ? L.t("Сніг") : k < 85 ? L.t("Злива") : k < 87 ? L.t("Снігопад") : k < 95 ? L.t("Дощ") : L.t("Гроза") }
    function deg(n) { return Math.round(n) + "°" }
    function shade(k, night) { return real && k === 0 && !night ? "#ffd60a" : ink }
    readonly property string range: wx ? "↑" + deg(wx.daily.temperature_2m_max[0]) + "  ↓" + deg(wx.daily.temperature_2m_min[0]) : ""
    component Hours: Row {
        id: hs
        property int n: 6
        Repeater { model: v.wx && hs.visible ? hs.n : 0
            Column { id: c; required property int index; width: hs.width / hs.n; spacing: 5
                T { anchors.horizontalCenter: parent.horizontalCenter; color: v.soft(0.65); text: c.index ? v.wx.hourly.time[c.index].slice(11, 13) : L.t("Зараз"); font { pixelSize: 11; weight: 600 } }
                SkyIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 24; height: 24; running: v.play; sky: v.name(v.wx.hourly.weather_code[c.index]); night: v.wx.hourly.is_day[c.index] === 0; tint: v.shade(v.wx.hourly.weather_code[c.index], night) }
                T { anchors.horizontalCenter: parent.horizontalCenter; color: v.ink; text: v.deg(v.wx.hourly.temperature_2m[c.index]); font { pixelSize: 14; weight: 600 } } } }
    }
    T { visible: !v.wx; anchors.centerIn: parent; width: parent.width - 30; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: v.soft(0.65); text: L.t("Погоди поки немає") }
    Item { visible: v.look === "small" && !!v.wx; anchors.fill: parent; anchors.margins: 18
        T { width: parent.width; color: v.ink; text: L.t(v.cfg.city); font { pixelSize: 15; weight: 600 } }
        T { y: 15; x: -2; color: v.ink; text: v.wx ? v.deg(v.wx.current.temperature_2m) : ""; font { pixelSize: 44; weight: 300 } }
        SkyIcon { y: 74; width: 22; height: 22; running: v.play && v.look === "small"; sky: v.s.sky; night: v.dark; tint: v.shade(v.code, v.dark) }
        T { y: 99; width: parent.width; color: v.ink; text: v.s.sky; font { pixelSize: 12; weight: 600 } }
        T { y: 116; width: parent.width; color: v.ink; text: v.range; font { pixelSize: 12; weight: 600 } } }
    Item { visible: v.look !== "small" && !!v.wx; anchors.fill: parent; anchors.margins: 18
        T { width: 180; color: v.ink; text: L.t(v.cfg.city); font { pixelSize: 15; weight: 600 } }
        T { y: 14; x: -2; color: v.ink; text: v.wx ? v.deg(v.wx.current.temperature_2m) : ""; font { pixelSize: 38; weight: 300 } }
        SkyIcon { anchors.right: parent.right; y: 0; width: 20; height: 20; running: v.play && v.look !== "small"; sky: v.s.sky; night: v.dark; tint: v.shade(v.code, v.dark) }
        T { anchors.right: parent.right; y: 24; width: 180; horizontalAlignment: Text.AlignRight; color: v.ink; text: v.s.sky; font { pixelSize: 12; weight: 600 } }
        T { anchors.right: parent.right; y: 41; color: v.ink; text: v.range; font { pixelSize: 12; weight: 600 } }
        Hours { visible: v.look !== "small"; x: -6; y: 70; width: parent.width + 12 }
        // дні: смужка показує, де мінімум і максимум дня серед усього тижня
        Item { id: wk; visible: v.look === "large"; y: 146; width: parent.width; height: 178
            readonly property var lows: v.wx ? v.wx.daily.temperature_2m_min.slice(0, 5) : []
            readonly property var highs: v.wx ? v.wx.daily.temperature_2m_max.slice(0, 5) : []
            readonly property real lo: Math.min(...lows)
            readonly property real span: Math.max(1, Math.max(...highs) - lo)
            Repeater { model: wk.visible ? wk.lows.length : 0
                Item { id: r; required property int index; y: index * 36; width: wk.width; height: 36
                    readonly property real a: (wk.lows[index] - wk.lo) / wk.span
                    readonly property real b: (wk.highs[index] - wk.lo) / wk.span
                    Rectangle { width: parent.width; height: 1; color: v.soft(0.18) }
                    T { width: 74; anchors.verticalCenter: parent.verticalCenter; color: v.ink; text: r.index ? v.cap(L.loc.toString(new Date(v.wx.daily.time[r.index] + "T12:00"), "ddd")) : L.t("Сьогодні"); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; font { pixelSize: 14; weight: 600 } }
                    SkyIcon { x: 82; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; running: v.play; sky: v.name(v.wx.daily.weather_code[r.index]); tint: v.shade(v.wx.daily.weather_code[r.index], false) }
                    T { x: 116; width: 36; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; color: v.soft(0.6); text: v.deg(wk.lows[r.index]); font { pixelSize: 14; weight: 600 } }
                    Rectangle { x: 164; anchors.verticalCenter: parent.verticalCenter; width: 112; height: 5; radius: 2.5; color: v.soft(0.16)
                        Rectangle { x: parent.width * r.a; width: Math.max(8, parent.width * (r.b - r.a)); height: 5; radius: 2.5
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: v.tone("cyan") } GradientStop { position: 1; color: v.tone("yellow") } } } }
                    T { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: v.ink; text: v.deg(wk.highs[r.index]); font { pixelSize: 14; weight: 600 } } } } } }
}
