import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import qs.qml.core
Row {
    id: w
    property var cfg
    property var data_: null
    readonly property var cur: data_?.current ?? null
    readonly property var daily: data_?.daily ?? null
    readonly property color accent: cfg.color1
    spacing: 10
    onVisibleChanged: if (visible) get.running = true
    function kind(k) { return k < 2 ? "sun" : k < 50 ? "cloud" : (k >= 71 && k < 78) || k === 85 || k === 86 ? "snow" : "rain" }
    function name(k) { return k === 0 ? L.t("Ясно") : k < 4 ? L.t("Хмарно") : k < 50 ? L.t("Туман") : k === 85 || k === 86 ? L.t("Снігопад") : kind(k) === "snow" ? L.t("Сніг") : k >= 80 && k < 83 ? L.t("Злива") : k < 95 ? L.t("Дощ") : L.t("Гроза") }
    function deg(t) { return Math.round(t) + "°" }
    function mins(iso) { return Number(iso.slice(11, 13)) * 60 + Number(iso.slice(14, 16)) }
    function tinted(a) { return Qt.rgba(accent.r, accent.g, accent.b, a) }
    Process {
        id: get
        command: ["curl", "-sf", "--max-time", "10", "https://api.open-meteo.com/v1/forecast?latitude=" + w.cfg.lat + "&longitude=" + w.cfg.lon + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&forecast_hours=8&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&forecast_days=6&timezone=auto"]
        stdout: StdioCollector { onStreamFinished: if (text) w.data_ = JSON.parse(text) }
    }

    // зараз
    Rectangle {
        width: 308; height: 300; radius: 24
        gradient: Gradient {
            GradientStop { position: 0; color: w.tinted(0.2) }
            GradientStop { position: 0.75; color: Theme.fade(0.07) }
        }
        T { x: 20; y: 16; width: 170; text: L.t(w.cfg.city); font { pixelSize: 16; bold: true } }
        T { x: 20; y: 38; text: w.cur ? w.name(w.cur.weather_code) : L.t("Завантаження…"); opacity: 0.65 }
        SkyIcon {
            x: 184; y: 24; width: 104; height: 104; tint: w.accent
            sky: w.cur ? w.name(w.cur.weather_code) : L.t("Хмарно")
            night: w.cur?.is_day === 0
            running: w.visible && w.cfg.weatherAnim
        }
        T { x: 18; y: 58; text: w.cur ? w.deg(w.cur.temperature_2m) : "--"; font { pixelSize: 80; bold: true } }
        Row {
            x: 20; y: 160; spacing: 12; visible: !!w.daily
            T { text: w.daily ? "↑ " + w.deg(w.daily.temperature_2m_max[0]) : ""; font.bold: true }
            T { text: w.daily ? "↓ " + w.deg(w.daily.temperature_2m_min[0]) : ""; opacity: 0.6 }
        }

        // хід сонця від сходу до заходу
        Item {
            id: sun
            x: 20; y: 190; width: 268; height: 32; visible: !!w.daily
            readonly property real rise: w.daily ? w.mins(w.daily.sunrise[0]) : 0
            readonly property real fall: w.daily ? w.mins(w.daily.sunset[0]) : 1
            readonly property real k: w.cur ? Math.max(0, Math.min(1, (w.mins(w.cur.time) - rise) / Math.max(1, fall - rise))) : 0
            Rectangle { y: 5; width: parent.width; height: 4; radius: 2; color: Theme.fade(0.12) }
            Rectangle { y: 5; width: parent.width * sun.k; height: 4; radius: 2; color: w.accent }
            Rectangle { x: (parent.width - 14) * sun.k; width: 14; height: 14; radius: 7; color: w.accent; border { width: 3; color: Theme.bg } }
            T { y: 17; text: w.daily ? L.t("Схід ") + w.daily.sunrise[0].slice(11) : ""; font.pixelSize: 11; opacity: 0.6 }
            T { y: 17; anchors.right: parent.right; text: w.daily ? L.t("Захід ") + w.daily.sunset[0].slice(11) : ""; font.pixelSize: 11; opacity: 0.6 }
        }
        Row {
            x: 10; y: 236; spacing: 6
            Repeater {
                model: w.cur ? [[L.t("Відчувається"), w.deg(w.cur.apparent_temperature)], [L.t("Вологість"), w.cur.relative_humidity_2m + "%"], [L.t("Вітер"), Math.round(w.cur.wind_speed_10m) + L.t(" км/год")]] : []
                Rectangle {
                    required property var modelData
                    width: 92; height: 54; radius: 16; color: Theme.fade(0.07)
                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 8; text: parent.modelData[0]; font.pixelSize: 11; opacity: 0.6 }
                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 26; text: parent.modelData[1]; font.bold: true }
                }
            }
        }
    }
    Column {
        spacing: 8

        // найближчі години: температура плавною лінією
        Rectangle {
            id: hours
            width: 562; height: 122; radius: 24; color: Theme.fade(0.07)
            // перша точка: справжня поточна температура, щоб збігалась із великою цифрою
            readonly property var temps: w.data_ ? [w.data_.current.temperature_2m, ...w.data_.hourly.temperature_2m.slice(1)] : []
            readonly property real cell: width / Math.max(1, temps.length)
            readonly property real lo: Math.min(...temps)
            readonly property real span: Math.max(3, Math.max(...temps) - lo)
            function px(n) { return cell * (n + 0.5) }
            function py(n) { return 102 - 24 * (temps[n] - lo) / span }
            readonly property string line: {
                if (temps.length < 2) return ""
                let p = "M0 " + py(0) + " L" + px(0) + " " + py(0)
                for (let n = 1; n < temps.length; n++) {
                    const m = (px(n - 1) + px(n)) / 2
                    p += " C" + m + " " + py(n - 1) + " " + m + " " + py(n) + " " + px(n) + " " + py(n)
                }
                return p + " L" + width + " " + py(temps.length - 1)
            }
            Item {
                id: plot
                height: parent.height; clip: true
                width: parent.width * grow
                property real grow: 1
                NumberAnimation on grow { id: draw; from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
                Connections { target: w; function onVisibleChanged() { if (w.visible) draw.restart() } }
                Shape {
                    width: hours.width; height: hours.height; visible: hours.line !== ""
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: "transparent"
                        fillGradient: LinearGradient {
                            y1: 80; y2: 121
                            GradientStop { position: 0; color: w.tinted(0.3) }
                            GradientStop { position: 1; color: w.tinted(0) }
                        }
                        PathSvg { path: hours.line ? hours.line + " V121 H0 Z" : "" }
                    }
                    ShapePath {
                        strokeColor: w.accent; strokeWidth: 2.5; fillColor: "transparent"
                        PathSvg { path: hours.line }
                    }
                }
            }
            Repeater {
                model: w.data_ ? w.data_.hourly.time : []
                Item {
                    id: hour
                    required property string modelData
                    required property int index
                    x: hours.cell * index; width: hours.cell; height: hours.height
                    transform: Appear { from: 20; delay: hour.index * 40; key: w.visible }
                    T {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 10; font { pixelSize: 11; bold: hour.index === 0 }
                        text: hour.index === 0 ? L.t("Зараз") : hour.modelData.slice(11)
                        color: hour.index === 0 ? w.accent : Theme.text; opacity: hour.index === 0 ? 1 : 0.6
                    }
                    SkyIcon {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 29; width: 22; height: 22; running: false; tint: Theme.text
                        sky: w.name(hour.index === 0 ? w.data_.current.weather_code : w.data_.hourly.weather_code[hour.index])
                        night: (hour.index === 0 ? w.data_.current.is_day : w.data_.hourly.is_day[hour.index]) === 0
                    }
                    T { anchors.horizontalCenter: parent.horizontalCenter; y: hours.py(hour.index) - 24; text: w.deg(hours.temps[hour.index]); font.bold: true }
                    Rectangle {
                        visible: hour.index === 0
                        x: parent.width / 2 - 5; y: hours.py(0) - 5; width: 10; height: 10; radius: 5; color: Theme.text; border { width: 2; color: w.accent }
                    }
                }
            }
        }

        // шість днів
        Rectangle {
            width: 562; height: 170; radius: 24; color: Theme.fade(0.05)
            Column {
                y: 4
                Repeater {
                    model: w.daily ? w.daily.time.slice(0, 6) : []
                    Item {
                        id: day
                        required property string modelData
                        required property int index
                        readonly property var q: w.daily
                        readonly property real min: q.temperature_2m_min[index]
                        readonly property real max: q.temperature_2m_max[index]
                        readonly property int wet: q.precipitation_probability_max[index] ?? 0
                        readonly property real lo: Math.min(...q.temperature_2m_min)
                        readonly property real span: Math.max(1, Math.max(...q.temperature_2m_max) - lo)
                        width: 562; height: 27
                        transform: Appear { side: true; from: 60; delay: 150 + day.index * 55; key: w.visible }
                        T {
                            x: 18; anchors.verticalCenter: parent.verticalCenter; font.bold: day.index === 0
                            text: {
                                if (day.index === 0) return L.t("Сьогодні")
                                const s = L.loc.toString(new Date(day.modelData + "T12:00"), "dddd")
                                return s[0].toUpperCase() + s.slice(1)
                            }
                        }
                        SkyIcon { x: 122; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; running: false; tint: Theme.text; sky: w.name(day.q.weather_code[day.index]) }
                        T { x: 150; anchors.verticalCenter: parent.verticalCenter; text: day.wet + "%"; font.pixelSize: 11; color: w.accent; opacity: day.wet >= 30 ? 1 : 0.45 }
                        T { x: 190; width: 36; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: w.deg(day.min); opacity: 0.6 }
                        Rectangle {
                            id: track
                            x: 240; anchors.verticalCenter: parent.verticalCenter; width: 260; height: 6; radius: 3; color: Theme.fade(0.1)
                            Rectangle {
                                x: Math.min(track.width - width, track.width * (day.min - day.lo) / day.span)
                                width: Math.max(6, track.width * (day.max - day.min) / day.span)
                                height: 6; radius: 3
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: w.tinted(0.35) }
                                    GradientStop { position: 1; color: w.accent }
                                }
                            }
                            // де температура зараз
                            Rectangle {
                                visible: day.index === 0 && !!w.cur
                                x: w.cur ? Math.max(0, Math.min(track.width - 10, track.width * (w.cur.temperature_2m - day.lo) / day.span - 5)) : 0
                                y: -2; width: 10; height: 10; radius: 5; color: Theme.text; border { width: 2; color: Theme.bg }
                            }
                        }
                        T { x: 508; width: 36; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: w.deg(day.max); font.bold: true }
                    }
                }
            }
        }
    }
}
