import QtQuick
import QtQuick.Shapes
import qs.qml.core

// одна позначка на знімку. m: { id, k вид, x, y, x2, y2, pts, hue, w товщина, t текст, n число }
Item {
    id: k
    property var m
    property string still            // сам знімок, для розмиття
    property size full
    property bool picked: false
    property color accent
    readonly property string kind: m?.k ?? ""
    readonly property rect box: m ? bounds(m) : Qt.rect(0, 0, 0, 0)
    readonly property real ww: m?.w ?? 4
    anchors.fill: parent
    z: kind === "blur" ? 0 : kind === "mark" ? 1 : 2

    function bounds(m) {
        if (m.k === "pen" || m.k === "mark") { let a = 1e9, b = 1e9, c = -1e9, d = -1e9; for (const p of m.pts) { a = Math.min(a, p[0]); b = Math.min(b, p[1]); c = Math.max(c, p[0]); d = Math.max(d, p[1]) } return Qt.rect(a, b, c - a, d - b) }
        if (m.k === "text") return Qt.rect(m.x, m.y, words.implicitWidth, words.implicitHeight)
        if (m.k === "num") { const r = m.w * 4.4; return Qt.rect(m.x - r, m.y - r, r * 2, r * 2) }
        return Qt.rect(Math.min(m.x, m.x2), Math.min(m.y, m.y2), Math.abs(m.x2 - m.x), Math.abs(m.y2 - m.y))
    }
    // лінія від руки: крізь середини відрізків, тому без кутів
    function smooth(p) {
        if (!p?.length) return ""
        if (p.length < 3) return `M${p[0][0]} ${p[0][1]} L${p[p.length - 1][0] + 0.1} ${p[p.length - 1][1]}`
        let s = `M${p[0][0]} ${p[0][1]}`
        for (let i = 1; i < p.length - 1; i++) s += ` Q${p[i][0]} ${p[i][1]} ${(p[i][0] + p[i + 1][0]) / 2} ${(p[i][1] + p[i + 1][1]) / 2}`
        const z = p[p.length - 1]; return s + ` L${z[0]} ${z[1]}`
    }
    readonly property string path: {
        if (!m) return ""
        const b = box, r = Math.min(ww * 2, b.width / 2, b.height / 2)
        if (kind === "pen" || kind === "mark") return smooth(m.pts)
        if (kind === "line") return `M${m.x} ${m.y} L${m.x2 + 0.1} ${m.y2}`
        if (kind === "rect") return `M${b.x + r} ${b.y} H${b.right - r} Q${b.right} ${b.y} ${b.right} ${b.y + r} V${b.bottom - r} Q${b.right} ${b.bottom} ${b.right - r} ${b.bottom} H${b.x + r} Q${b.x} ${b.bottom} ${b.x} ${b.bottom - r} V${b.y + r} Q${b.x} ${b.y} ${b.x + r} ${b.y} Z`
        if (kind === "oval") return `M${b.x} ${b.y + b.height / 2} a${b.width / 2} ${b.height / 2} 0 1 0 ${b.width} 0 a${b.width / 2} ${b.height / 2} 0 1 0 ${-b.width} 0 Z`
        return ""
    }
    // стрілка: тіло ширшає до вістря
    readonly property string dart: {
        if (!m || kind !== "arrow") return ""
        const dx = m.x2 - m.x, dy = m.y2 - m.y, l = Math.hypot(dx, dy); if (l < 1) return ""
        const u = dx / l, v = dy / l, h = Math.min(l * 0.6, ww * 6.5), a = ww * 0.35, b = ww * 0.75, c = ww * 3.1, n = l - h * 0.82, q = l - h
        const at = (f, s) => `${m.x + u * f - v * s} ${m.y + v * f + u * s}`
        return `M${at(0, a)} L${at(n, b)} L${at(q, c)} L${at(l, 0)} L${at(q, -c)} L${at(n, -b)} L${at(0, -a)} Z`
    }
    Loader {
        anchors.fill: parent; active: ["pen", "line", "rect", "oval", "mark", "arrow"].indexOf(k.kind) >= 0
        opacity: k.kind === "mark" ? 0.42 : 1
        layer.enabled: k.kind === "mark"; layer.textureSize: Qt.size(k.full.width, k.full.height)
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: k.kind === "arrow" ? "transparent" : k.m.hue; strokeWidth: k.kind === "arrow" ? -1 : k.kind === "mark" ? k.ww * 4 : k.ww
                fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: k.path }
            }
            ShapePath { strokeColor: k.kind === "arrow" ? k.m.hue : "transparent"; strokeWidth: k.kind === "arrow" ? k.ww * 0.5 : -1; joinStyle: ShapePath.RoundJoin; fillColor: k.kind === "arrow" ? k.m.hue : "transparent"; PathSvg { path: k.dart } }
        }
    }
    // великі клітинки: під ними вже нічого не прочитати
    Loader {
        active: k.kind === "blur"; x: Math.round(k.box.x); y: Math.round(k.box.y); width: Math.round(k.box.width); height: Math.round(k.box.height)
        sourceComponent: Item { clip: true
            Image { x: -parent.parent.x; y: -parent.parent.y; width: k.full.width; height: k.full.height; smooth: false; asynchronous: false; source: k.still; sourceSize: Qt.size(Math.max(8, Math.round(k.full.width / k.ww)), Math.max(8, Math.round(k.full.height / k.ww))) } }
    }
    Text { id: words; visible: k.kind === "text"; x: k.m?.x ?? 0; y: k.m?.y ?? 0; text: k.kind === "text" ? k.m.t : ""; textFormat: Text.PlainText; color: k.m?.hue ?? "#ffffff"; font { family: Theme.face; pixelSize: Math.max(8, k.ww * 6); bold: true }
        style: Text.Outline; styleColor: Qt.color(color).hslLightness > 0.45 ? "#66000000" : "#99ffffff" }
    Rectangle { visible: k.kind === "num"; x: k.box.x; y: k.box.y; width: k.box.width; height: width; radius: width / 2; color: k.m?.hue ?? "#ffffff"; border { width: k.ww * 0.6; color: "#ffffff" }
        Text { anchors.centerIn: parent; text: k.m?.n ?? ""; color: parent.color.hslLightness > 0.6 ? "#000000" : "#ffffff"; font { family: Theme.face; pixelSize: Math.max(8, k.ww * 4.6); bold: true } } }
}
