import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

Item {
    id: ex
    property var cfg
    property var s
    property int page: 0
    property int month: 0
    property var days: []
    property int armed: -1
    readonly property var uk: L.loc
    readonly property date first: new Date(s.now.getFullYear(), s.now.getMonth() + month, 1)
    height: 300

    onPageChanged: { armed = -1; month = 0; appear.restart(); if (page === 2) forecast.running = true }
    ParallelAnimation {
        id: appear
        NumberAnimation { target: ex; property: "opacity"; from: 0; to: 1; duration: 260 }
        NumberAnimation { target: move; property: "x"; from: 40; to: 0; duration: ex.cfg.animationMs * Load.k; easing.type: Load.back }
    }
    transform: Translate { id: move }

    component Btn: Rectangle {
        property string label
        signal clicked()
        height: 36; radius: 18; color: m.containsMouse ? Theme.fade(0.18) : Theme.fade(0.08)
        scale: m.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 150 * Load.k; easing.type: Load.back } }
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        T { anchors.centerIn: parent; text: parent.label }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: parent.clicked() }
    }

    // календар
    Item {
        anchors.fill: parent; visible: ex.page === 1
        Btn { width: 44; label: "‹"; onClicked: ex.month-- }
        Btn { anchors.right: parent.right; width: 44; label: "›"; onClicked: ex.month++ }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 7; text: ex.uk.standaloneMonthName(ex.first.getMonth()) + " " + ex.first.getFullYear(); font { pixelSize: 17; bold: true } }
        Grid {
            y: 46; columns: 7
            Repeater {
                model: [L.t("Пн"), L.t("Вт"), L.t("Ср"), L.t("Чт"), L.t("Пт"), L.t("Сб"), L.t("Нд")]
                T { required property string modelData; width: 80; height: 24; horizontalAlignment: Text.AlignHCenter; text: modelData; opacity: 0.55 }
            }
            Repeater {
                model: 42
                Item {
                    required property int index
                    readonly property date day: new Date(ex.first.getFullYear(), ex.first.getMonth(), index - (ex.first.getDay() + 6) % 7 + 1)
                    readonly property bool today: day.toDateString() === ex.s.now.toDateString()
                    width: 80; height: 38
                    Rectangle { anchors.centerIn: parent; width: 34; height: 34; radius: 17; color: ex.cfg.color1; visible: parent.today }
                    T { anchors.centerIn: parent; text: parent.day.getDate(); color: parent.today ? Theme.bg : Theme.text; opacity: parent.day.getMonth() === ex.first.getMonth() ? 1 : 0.3 }
                }
            }
        }
    }

    // погода на тиждень
    Process {
        id: forecast
        command: ["curl", "-sf", "--max-time", "10", "https://api.open-meteo.com/v1/forecast?latitude=" + ex.cfg.lat + "&longitude=" + ex.cfg.lon + "&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return
                const w = JSON.parse(text).daily
                ex.days = w.time.map((t, i) => ({ date: new Date(t + "T12:00"), code: w.weather_code[i], max: Math.round(w.temperature_2m_max[i]), min: Math.round(w.temperature_2m_min[i]) }))
            }
        }
    }
    Column {
        width: parent.width; spacing: 5; visible: ex.page === 2
        T { visible: ex.days.length === 0; text: L.t("Прогноз ще не завантажився. Перевір мережу.") }
        Repeater {
            model: ex.days
            Rectangle {
                required property var modelData
                width: 560; height: 38; radius: 14; color: Theme.fade(0.07)
                readonly property int k: modelData.code
                T { x: 16; anchors.verticalCenter: parent.verticalCenter; text: ex.uk.toString(parent.modelData.date, "dddd, d MMM") }
                T { x: 250; anchors.verticalCenter: parent.verticalCenter; opacity: 0.65; text: parent.k === 0 ? L.t("Ясно") : parent.k < 4 ? L.t("Хмарно") : parent.k < 50 ? L.t("Туман") : parent.k < 70 ? L.t("Дощ") : parent.k < 80 ? L.t("Сніг") : parent.k < 85 ? L.t("Злива") : parent.k < 95 ? L.t("Снігопад") : L.t("Гроза") }
                T { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.max + "° / " + parent.modelData.min + "°"; font.bold: true }
            }
        }
    }

    // живлення: тримай, поки хвиля не заповнить кнопку
    Grid {
        columns: 2; spacing: 10; visible: ex.page === 4
        Repeater {
            model: [L.t("Сон"), L.t("Перезавантажити"), L.t("Вимкнути"), L.t("Вийти з Hyprland").replace("Hyprland", Wm.title)]
            Rectangle {
                id: hold
                required property string modelData
                required property int index
                property real level: 0
                property real phase: 0
                width: 275; height: 110; radius: 22; color: Theme.fade(0.08)
                transform: Appear { from: 40; delay: index * 70; key: hold.visible }
                scale: area.pressed ? 0.96 : area.containsMouse ? 1.02 : 1
                Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
                onLevelChanged: wave.requestPaint()
                onPhaseChanged: wave.requestPaint()
                onVisibleChanged: if (!visible) { fill.stop(); drain.stop(); level = 0 }

                function run() {
                    level = 0
                    ex.s.open = false
                    if (index === 3) Wm.exit()
                    else Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/sys.sh"), ["suspend", "reboot", "poweroff"][index]])
                }

                NumberAnimation { id: fill; target: hold; property: "level"; to: 1; onFinished: hold.run() }
                NumberAnimation { id: drain; target: hold; property: "level"; to: 0; duration: 450; easing.type: Easing.OutCubic }
                NumberAnimation on phase { from: 0; to: 6.2832; duration: 900; loops: Animation.Infinite; running: hold.visible && hold.level > 0 }

                Canvas {
                    id: wave
                    anchors.fill: parent
                    onPaint: {
                        const c = getContext("2d")
                        c.reset()
                        if (hold.level <= 0) return
                        c.beginPath()
                        c.roundedRect(0, 0, width, height, hold.radius, hold.radius)
                        c.clip()
                        const top = height - (height + 16) * hold.level
                        const layer = (shift, alpha) => {
                            c.globalAlpha = alpha
                            c.fillStyle = ex.cfg.color1
                            c.beginPath()
                            c.moveTo(0, height)
                            for (let px = 0; px <= width + 4; px += 4)
                                c.lineTo(px, top + 8 + Math.sin(px / 34 + hold.phase + shift) * 7)
                            c.lineTo(width, height)
                            c.fill()
                        }
                        layer(2.2, 0.4)
                        layer(0, 1)
                    }
                }

                Column {
                    anchors.centerIn: parent; spacing: 4
                    T { anchors.horizontalCenter: parent.horizontalCenter; text: hold.modelData; font { pixelSize: 15; bold: true } color: hold.level > 0.55 ? Theme.bg : Theme.text }
                    T { anchors.horizontalCenter: parent.horizontalCenter; text: area.pressed ? L.t("Тримай…") : L.t("Затисни"); font.pixelSize: 11; opacity: 0.65; color: hold.level > 0.4 ? Theme.bg : Theme.text }
                }

                MouseArea {
                    id: area; anchors.fill: parent; hoverEnabled: true
                    onPressed: { Sfx.hold(true); drain.stop(); fill.duration = 1500 * (1 - hold.level); fill.start() }
                    onReleased: { Sfx.hold(false); fill.stop(); drain.start() }
                    onCanceled: { Sfx.hold(false); fill.stop(); drain.start() }
                }
            }
        }
    }
}
