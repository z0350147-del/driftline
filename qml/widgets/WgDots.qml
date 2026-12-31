import QtQuick
import qs.qml.core

// світлодіодне табло: сітка крапок. rows: рядки зі знаків, « » вимкнено, «#» світить, «*» світить акцентом, «-» ледь світить.
// Малюнок це крихітна картинка, по квадратику на крапку, а круглими їх робить відеокарта: за будь-якого збільшення чітко
Item {
    id: w
    property var rows: []
    property real step: 10          // відстань між крапками
    property color tint
    property color ink: "#f4f4f5"
    property real off: 0.1
    readonly property int nx: rows.length ? rows[0].length : 1
    readonly property int ny: Math.max(1, rows.length)
    width: nx * step; height: ny * step
    readonly property var font: ({
        "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"], "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"], "3": ["01110", "10001", "00001", "00110", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"], "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"], "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"], "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
        ":": ["0", "0", "1", "0", "1", "0", "0"], "-": ["000", "000", "000", "111", "000", "000", "000"], "°": ["11", "11", "00", "00", "00", "00", "00"],
        "%": ["11001", "11001", "00010", "00100", "01000", "10011", "10011"], " ": ["0", "0", "0", "0", "0", "0", "0"] })
    // слово з цифр у рядки крапок
    function type(text, mark) {
        const out = ["", "", "", "", "", "", ""]
        for (const c of String(text)) { const g = font[c]; if (g) for (let i = 0; i < 7; i++) out[i] += (out[i] ? " " : "") + g[i].replace(/1/g, mark ?? "#").replace(/0/g, " ") }
        return out
    }
    onRowsChanged: pic.requestPaint()
    Canvas {
        id: pic
        readonly property int sq: 6      // з запасом, щоб дробовий масштаб екрана не змішував сусідів
        width: w.nx * sq; height: w.ny * sq; renderStrategy: Canvas.Immediate; smooth: false
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.fillStyle = "#000000"; c.fillRect(0, 0, width, height)
            for (let y = 0; y < w.rows.length; y++) for (let x = 0; x < w.rows[y].length; x++) {
                const k = w.rows[y][x]; if (k === " ") continue
                c.fillStyle = k === "*" ? "#ffff00" : k === "-" ? "#480000" : "#ff0000"; c.fillRect(x * sq, y * sq, sq, sq)
            }
        }
    }
    ShaderEffectSource { id: tex; sourceItem: pic; hideSource: true; smooth: false; textureSize: Qt.size(pic.width, pic.height); visible: false; width: 1; height: 1 }
    ShaderEffect {
        anchors.fill: parent
        property var src: tex
        property size grid: Qt.size(w.nx, w.ny)
        property color ink: w.ink
        property color tint: w.tint
        property real off: w.off
        property real soft: Math.min(0.2, 0.7 / w.step)
        fragmentShader: "../../shaders/dots.frag.qsb"
    }
}
