.pragma library

// перехід між робочими столами: варіанти, lua для Hyprland і та сама математика для прикладу

const styles = ["slide", "slidefade", "fade"]
const dirs = ["", "vert", "left", "right", "top", "bottom"]
const smooth = [0.16, 1, 0.3, 1]

function make(id, a, b, ms, extra) {
    return Object.assign({ preset: id, on: true, in: a, out: b || a, ms: ms, curve: "bezier", bez: smooth.slice(), spring: [1, 200, 24] }, extra || {})
}
function side(style, dir, pct) { return { style: style, dir: dir || "", pct: pct === undefined ? 100 : pct } }

// id, далі параметри; назви живуть у SpacePick.qml
const presets = [
    { preset: "default", on: false },
    make("slide", side("slide"), null, 400),
    make("vert", side("slide", "vert"), null, 400),
    make("fade", side("fade"), null, 300),
    make("slidefade", side("slidefade", "", 25), null, 500),
    make("vertfade", side("slidefade", "vert", 25), null, 500),
    make("hint", side("slidefade", "", 8), null, 300),
    make("cover", side("slide"), side("fade"), 450),
    make("reveal", side("fade"), side("slide"), 450),
    make("drop", side("slide", "top"), side("fade"), 500),
    make("rise", side("slide", "bottom"), side("fade"), 500),
    make("shelf", side("slide"), side("slidefade", "", 40), 500),
    make("leftin", side("slide", "left"), side("slidefade", "right", 30), 450),
    make("updown", side("slide", "top"), side("slide", "bottom"), 550, { bez: [0.65, 0, 0.35, 1] }),
    make("bounce", side("slide"), null, 500, { bez: [0.34, 1.45, 0.64, 1] }),
    // пружини швидкі: перебиту анімацію Hyprland докручує стрибком, і що повільніша, то помітніше
    make("spring", side("slide"), null, 500, { curve: "spring", spring: [1, 320, 26] }),
    make("softspring", side("slidefade", "vert", 30), null, 500, { curve: "spring", spring: [1.2, 300, 32] }),
    make("snap", side("slidefade", "", 15), null, 180),
    make("cinema", side("slidefade", "", 60), null, 900, { bez: [0.76, 0, 0.24, 1] }),
    { preset: "off", on: false }
]

const curves = [
    ["smooth", smooth],
    ["linear", [0, 0, 1, 1]],
    ["in", [0.42, 0, 1, 1]],
    ["out", [0, 0, 0.58, 1]],
    ["inout", [0.65, 0, 0.35, 1]],
    ["overshoot", [0.34, 1.45, 0.64, 1]],
    ["windup", [0.36, -0.4, 0.66, 1]],
    ["sharp", [0.87, 0, 0.13, 1]]
]

function num(v, lo, hi, or) { v = Number(v); return isFinite(v) ? Math.round(Math.max(lo, Math.min(hi, v)) * 1000) / 1000 : or }
function cleanSide(s) {
    s = s || {}
    return { style: styles.indexOf(s.style) >= 0 ? s.style : "slide", dir: dirs.indexOf(s.dir) >= 0 ? s.dir : "", pct: num(s.pct, 5, 100, 100) }
}
// settings.json можна правити руками: у lua не має потрапити нічого зайвого
function clean(a) {
    a = a || {}
    const id = String(a.preset || "default")
    if (id === "default" || id === "off") return { preset: id, on: false }
    const b = a.bez || smooth, s = a.spring || [1, 200, 24]
    return {
        preset: id, on: true, in: cleanSide(a.in), out: cleanSide(a.out),
        ms: num(a.ms, 80, 2000, 400), curve: a.curve === "spring" ? "spring" : "bezier",
        bez: [num(b[0], 0, 1, 0.16), num(b[1], -1, 2, 1), num(b[2], 0, 1, 0.3), num(b[3], -1, 2, 1)],
        spring: [num(s[0], 0.6, 5, 1), num(s[1], 1, 1000, 200), num(s[2], 1, 100, 24)]
    }
}

function style(s) {
    if (s.style === "fade") return "fade"
    let r = s.style
    if (s.dir === "vert") r += "vert"
    else if (s.dir) r += " " + s.dir
    if (s.pct < 100) r += " " + Math.round(s.pct) + "%"
    return r
}

function lua(a) {
    a = clean(a)
    let r = "-- пише Driftline, не редагуй\n"
    if (a.preset === "default") return r
    const leaves = ["workspaces", "workspacesIn", "workspacesOut"]
    if (a.preset === "off") return r + leaves.map(l => "hl.animation({ leaf = \"" + l + "\", enabled = false })\n").join("")
    let curve
    if (a.curve === "spring") {
        r += "hl.curve(\"driftSpacesSpring\", { type = \"spring\", mass = " + a.spring[0] + ", stiffness = " + a.spring[1] + ", damping = " + a.spring[2] + " })\n"
        curve = "spring = \"driftSpacesSpring\""
    } else {
        r += "hl.curve(\"driftSpaces\", { type = \"bezier\", points = { {" + a.bez[0] + ", " + a.bez[1] + "}, {" + a.bez[2] + ", " + a.bez[3] + "} } })\n"
        curve = "bezier = \"driftSpaces\""
    }
    const speed = Math.round(a.ms) / 100
    const each = [style(a.in), style(a.in), style(a.out)]
    return r + leaves.map((l, i) => "hl.animation({ leaf = \"" + l + "\", enabled = true, speed = " + speed + ", " + curve + ", style = \"" + each[i] + "\" })\n").join("")
}

// ── те саме, що рахує Hyprland ──

function bezierY(b, x) {
    const at = (t, p1, p2) => 3 * (1 - t) * (1 - t) * t * p1 + 3 * (1 - t) * t * t * p2 + t * t * t
    let lo = 0, hi = 1
    for (let i = 0; i < 24; i++) { const m = (lo + hi) / 2; if (at(m, b[0], b[2]) < x) lo = m; else hi = m }
    return at((lo + hi) / 2, b[1], b[3])
}

// положення пружини через t секунд: [значення, швидкість]
function spring(s, t) {
    const m = s[0], k = s[1], c = s[2], w = Math.sqrt(k / m), g = c / (2 * m), x0 = -1
    if (g < w - w * 1e-4) {
        const d = Math.sqrt(w * w - g * g), e = Math.exp(-g * t), sn = Math.sin(d * t), cs = Math.cos(d * t)
        return [1 + e * (x0 * cs + g * x0 / d * sn), -e * (w * w * x0 / d) * sn]
    }
    if (g <= w + w * 1e-4) {
        const e = Math.exp(-g * t), q = g * x0
        return [1 + e * (x0 + q * t), -e * g * q * t]
    }
    const root = Math.sqrt(g * g - w * w), r1 = -g + root, r2 = -g - root
    const A = -r2 * x0 / (r1 - r2), B = x0 - A
    return [1 + A * Math.exp(r1 * t) + B * Math.exp(r2 * t), A * r1 * Math.exp(r1 * t) + B * r2 * Math.exp(r2 * t)]
}

// скільки мілісекунд триває рух
function length(a) {
    if (!a.on) return 0
    if (a.curve !== "spring") return a.ms
    for (let t = 16; t < 6000; t += 16) { const v = spring(a.spring, t / 1000); if (Math.abs(1 - v[0]) <= 0.001 && Math.abs(v[1]) <= 0.001) return t }
    return 6000
}

function progress(a, ms) {
    if (!a.on || ms >= length(a)) return 1
    if (ms <= 0) return 0
    return a.curve === "spring" ? spring(a.spring, ms / 1000)[0] : bezierY(a.bez, ms / a.ms)
}

// зсув і прозорість стола на екрані w×h; up: ідемо на стіл з більшим номером
function frame(s, incoming, up, p, w, h) {
    let vert = s.dir === "vert"
    if (s.style !== "fade") {
        if (s.dir === "top") { up = false; vert = true }
        else if (s.dir === "bottom") { up = true; vert = true }
        else if (s.dir === "left") { up = false; vert = false }
        else if (s.dir === "right") { up = true; vert = false }
    }
    const alpha = s.style === "slide" ? 1 : Math.max(0, Math.min(1, incoming ? p : 1 - p))
    if (s.style === "fade") return { x: 0, y: 0, a: alpha }
    const far = (vert ? h : w) * s.pct / 100
    const off = incoming ? (up ? far : -far) * (1 - p) : (up ? -far : far) * p
    return { x: vert ? 0 : off, y: vert ? off : 0, a: alpha }
}
