import QtQuick
import qs.qml.core
import "spaces.js" as Spaces

// перехід між робочими столами: готові варіанти й конструктор. У Hyprland пише shell.qml (anim.lua)
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    readonly property var now: Spaces.clean(cfg.spaceAnim)
    // конструктору потрібні числа й тоді, коли вибрано «як у Hyprland» чи «без анімації»
    readonly property var work: now.on ? now : Spaces.clean(Spaces.presets[1])
    property bool open: false
    property bool split: false      // налаштовуємо кожен стіл окремо
    readonly property bool twin: !split && JSON.stringify(work["in"]) === JSON.stringify(work.out)
    readonly property int tall: 62 + grid.height + 46 + (open ? more.height + 8 : 0) + 12
    width: 776; height: tall

    readonly property var names: ({ default: L.t("Як у Hyprland"), slide: L.t("Ковзання"), vert: L.t("Вертикальне ковзання"), fade: L.t("Зникання"), slidefade: L.t("Ковзання з розчиненням"),
        vertfade: L.t("Вертикальне розчинення"), hint: L.t("Легкий зсув"), cover: L.t("Новий накриває"), reveal: L.t("Старий відлітає"), drop: L.t("Падає зверху"), rise: L.t("Виїжджає знизу"),
        shelf: L.t("Паралакс"), leftin: L.t("Завжди зліва"), updown: L.t("Зверху вниз"), bounce: L.t("З відскоком"), spring: L.t("Пружина"), softspring: L.t("М’яка пружина"),
        snap: L.t("Блискавка"), cinema: L.t("Як у кіно"), off: L.t("Без анімації"), custom: L.t("Свій варіант") })
    readonly property var curveNames: ({ smooth: L.t("Плавна"), linear: L.t("Рівна"), "in": L.t("Розгін"), out: L.t("Гальмування"), inout: L.t("Розгін і гальмування"), overshoot: L.t("Відскок"), windup: L.t("Замах"), sharp: L.t("Різка") })

    function set(v) { changed("spaceAnim", Spaces.clean(v)) }
    function put(patch) { set(Object.assign({}, work, patch, { preset: "custom" })) }
    // side: "in" або "out"; поки «однаково», міняємо обидва
    function part(side, patch) {
        const s = Object.assign({}, work[side], patch)
        put(twin ? { "in": s, out: s } : side === "in" ? { "in": s } : { out: s })
    }

    component Label: T { font.pixelSize: 12; opacity: 0.6 }
    component Knob: Item {
        id: knob
        property string title
        property string shown
        property real from: 0
        property real to: 1
        property real value: 0
        property real step: 1
        signal moved(real v)
        height: 28; width: 776
        T { anchors.verticalCenter: parent.verticalCenter; width: 150; text: knob.title }
        Slide {
            cfg: p.cfg; x: 160; width: knob.width - 250; anchors.verticalCenter: parent.verticalCenter
            value: (knob.value - knob.from) / (knob.to - knob.from)
            onMoved: v => knob.moved(Math.round((knob.from + v * (knob.to - knob.from)) / knob.step) * knob.step)
        }
        T { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: knob.shown; font.bold: true }
    }

    // ── готові варіанти ──
    Grid {
        id: grid
        y: 62; columns: 5; spacing: 9
        Repeater {
            model: Spaces.presets
            Rectangle {
                id: tile
                required property var modelData
                readonly property bool sel: p.now.preset === modelData.preset
                width: 148; height: 112; radius: 16
                color: Theme.fade(tm.containsMouse ? 0.12 : 0.05)
                border { width: sel ? 2 : 0; color: p.cfg.color1 }
                scale: tm.pressed ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
                Behavior on color { ColorAnimation { duration: 160 * Load.k } }
                SpaceShow { x: 8; y: 8; width: 132; height: 74; cfg: p.cfg; anim: Spaces.clean(tile.modelData); run: tm.containsMouse }
                T { x: 6; y: 89; width: 136; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; text: p.names[tile.modelData.preset]; font.pixelSize: 11; font.bold: tile.sel }
                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.split = false; p.set(tile.modelData) } }
            }
        }
    }

    Label { y: grid.y + grid.height + 20; width: 560; text: L.t("Зараз: ") + (p.names[p.now.preset] ?? p.names.custom) }
    Btn {
        anchors.right: parent.right; y: grid.y + grid.height + 10; cfg: p.cfg; on: p.open
        label: p.open ? L.t("Сховати") : L.t("Детальніше")
        onClicked: p.open = !p.open
    }

    // ── конструктор ──
    Column {
        id: more
        visible: p.open
        y: grid.y + grid.height + 54; width: 776; spacing: 12

        Row {
            spacing: 16
            Column {
                spacing: 8
                SpaceShow { width: 400; height: 225; radius: 16; cfg: p.cfg; anim: p.work; run: p.open && p.visible }
                Label { width: 400; wrapMode: Text.WordWrap; text: p.work.curve === "spring" ? L.t("Тривалість пружини: ") + Math.round(Spaces.length(p.work)) + " " + L.t("мс") : L.t("Крапки можна тягнути мишкою") }
            }
            Column {
                spacing: 8; width: 360
                Segment { cfg: p.cfg; tall: 28; value: p.work.curve; model: [[L.t("Крива Безьє"), "bezier"], [L.t("Пружина"), "spring"]]; onPicked: v => p.put({ curve: v }) }
                // графік: час праворуч, шлях угору
                Rectangle {
                    id: plot
                    width: 360; height: p.work.curve === "spring" ? 110 : 190; radius: 14; color: Theme.fade(0.06)
                    readonly property real lo: -0.5
                    readonly property real hi: 1.7
                    function px(x) { return 12 + x * (width - 24) }
                    function py(y) { return height - 8 - (y - lo) / (hi - lo) * (height - 16) }
                    Canvas {
                        id: paint
                        anchors.fill: parent
                        readonly property var a: p.work
                        readonly property color ink: p.cfg.color1
                        readonly property color dim: Theme.fade(0.35)
                        onAChanged: requestPaint()
                        onInkChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d"), q = plot
                            c.reset(); c.lineWidth = 1; c.strokeStyle = dim
                            for (const y of [0, 1]) { c.beginPath(); c.moveTo(q.px(0), q.py(y)); c.lineTo(q.px(1), q.py(y)); c.stroke() }
                            const all = Spaces.length(a)
                            c.lineWidth = 3; c.strokeStyle = ink; c.beginPath(); c.moveTo(q.px(0), q.py(0))
                            for (let i = 1; i <= 80; i++) c.lineTo(q.px(i / 80), q.py(Spaces.progress(a, all * i / 80)))
                            c.stroke()
                            if (a.curve !== "bezier") return
                            const b = a.bez
                            c.lineWidth = 1.5; c.strokeStyle = dim
                            c.beginPath(); c.moveTo(q.px(0), q.py(0)); c.lineTo(q.px(b[0]), q.py(b[1])); c.moveTo(q.px(1), q.py(1)); c.lineTo(q.px(b[2]), q.py(b[3])); c.stroke()
                        }
                    }
                    Repeater {
                        model: p.work.curve === "bezier" ? 2 : 0
                        Rectangle {
                            required property int index
                            x: plot.px(p.work.bez[index * 2]) - 9; y: plot.py(p.work.bez[index * 2 + 1]) - 9
                            width: 18; height: 18; radius: 9; color: p.cfg.color1; border { width: 3; color: Theme.text }
                        }
                    }
                    MouseArea {
                        property int held: 0
                        anchors.fill: parent; enabled: p.work.curve === "bezier"; preventStealing: true; cursorShape: Qt.PointingHandCursor
                        function drag(m) {
                            const b = p.work.bez.slice()
                            b[held * 2] = Math.max(0, Math.min(1, (m.x - 12) / (width - 24)))
                            b[held * 2 + 1] = Math.max(plot.lo, Math.min(plot.hi, plot.lo + (height - 8 - m.y) / (height - 16) * (plot.hi - plot.lo)))
                            p.put({ bez: b })
                        }
                        onPressed: m => {
                            const b = p.work.bez, far = i => Math.hypot(m.x - plot.px(b[i * 2]), m.y - plot.py(b[i * 2 + 1]))
                            held = far(0) <= far(1) ? 0 : 1
                            drag(m)
                        }
                        onPositionChanged: m => { if (pressed) drag(m) }
                    }
                }
                Label { visible: p.work.curve === "bezier"; text: "cubic-bezier(" + p.work.bez.map(v => v.toFixed(2)).join(", ") + ")" }
                Grid {
                    visible: p.work.curve === "bezier"; columns: 2; spacing: 6
                    Repeater {
                        model: Spaces.curves
                        Btn {
                            required property var modelData
                            cfg: p.cfg; implicitHeight: 28; width: 177; label: p.curveNames[modelData[0]]; on: p.work.bez.join() === modelData[1].join()
                            onClicked: p.put({ bez: modelData[1].slice() })
                        }
                    }
                }
                Repeater {
                    model: p.work.curve === "spring" ? [[L.t("Маса"), 0, 0.6, 3, 0.1], [L.t("Жорсткість"), 1, 20, 600, 5], [L.t("Гасіння"), 2, 3, 60, 1]] : []
                    Knob {
                        required property var modelData
                        width: 360; title: modelData[0]; from: modelData[2]; to: modelData[3]; step: modelData[4]
                        value: p.work.spring[modelData[1]]; shown: Number(value.toFixed(1))
                        onMoved: v => { const s = p.work.spring.slice(); s[modelData[1]] = v; p.put({ spring: s }) }
                    }
                }
            }
        }

        Knob {
            visible: p.work.curve === "bezier"
            title: L.t("Тривалість"); from: 100; to: 1500; step: 10; value: p.work.ms; shown: p.work.ms + " " + L.t("мс")
            onMoved: v => p.put({ ms: v })
        }
        Item {
            width: 776; height: 30
            T { anchors.verticalCenter: parent.verticalCenter; text: L.t("Однаково для обох столів") }
            Rectangle {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                width: 46; height: 26; radius: 13; color: p.twin ? p.cfg.color1 : Theme.fade(0.16)
                Behavior on color { ColorAnimation { duration: 220 * Load.k } }
                Rectangle { y: 3; x: p.twin ? 23 : 3; width: 20; height: 20; radius: 10; color: p.twin ? Theme.bg : Theme.text; Behavior on x { NumberAnimation { duration: 240 * Load.k; easing.type: Load.back } } }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -6
                    onClicked: {
                        Sfx.play(p.twin ? "off" : "on")
                        if (p.twin) p.split = true
                        else { p.split = false; p.put({ out: p.work["in"] }) }
                    }
                }
            }
        }
        Repeater {
            model: p.twin ? ["in"] : ["in", "out"]
            Column {
                id: half
                required property string modelData
                readonly property var s: p.work[modelData]
                spacing: 8
                T { text: p.twin ? L.t("Рух столів") : modelData === "in" ? L.t("Стіл, що приходить") : L.t("Стіл, що йде"); font.bold: true }
                Segment { cfg: p.cfg; tall: 28; value: half.s.style; model: [[L.t("Ковзання"), "slide"], [L.t("Ковзання з розчиненням"), "slidefade"], [L.t("Зникання"), "fade"]]; onPicked: v => p.part(half.modelData, { style: v }) }
                Segment { visible: half.s.style !== "fade"; cfg: p.cfg; tall: 28; value: half.s.dir; model: [[L.t("Вбік"), ""], [L.t("Вгору-вниз"), "vert"], [L.t("Зліва"), "left"], [L.t("Справа"), "right"], [L.t("Зверху"), "top"], [L.t("Знизу"), "bottom"]]; onPicked: v => p.part(half.modelData, { dir: v }) }
                Knob {
                    visible: half.s.style !== "fade"
                    title: L.t("Відстань"); from: 5; to: 100; step: 1; value: half.s.pct; shown: half.s.pct + "%"
                    onMoved: v => p.part(half.modelData, { pct: v })
                }
            }
        }
    }
}
