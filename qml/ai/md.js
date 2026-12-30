.pragma library
// Markdown у простий HTML для відповіді. Спершу екрануємо все, тому ні чужий HTML, ні картинки сюди не потраплять
function esc(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;") }
function words(t, c) {
    return t.split(/(`[^`]+`)/).map((p, i) => {
        if (i % 2) return `<code style="background-color:${c.box}">&nbsp;${esc(p.slice(1, -1))}&nbsp;</code>`
        // посилання ховаємо за мітками, щоб решта правил їх не зачепила
        const kept = [], keep = (name, url) => { kept.push(`<a href="${url}" style="color:${c.link}">${name}</a>`); return `\u0001${kept.length - 1}\u0002` }
        return esc(p.replace(/[\u0001\u0002]/g, "")).replace(/!?\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)/g, (m, n, u) => keep(n, u)).replace(/https?:\/\/(?:(?!&(?:quot|lt|gt);)[^\s<)\]])*(?!&(?:quot|lt|gt);)[^\s<)\].,;:!?]/g, u => keep(u, u))
            .replace(/\*\*(\S(?:.*?\S)?)\*\*/g, "<b>$1</b>").replace(/(^|[^\w*])\*(\S(?:[^*]*?\S)?)\*(?![\w*])/g, "$1<i>$2</i>").replace(/~~(\S.*?)~~/g, "<s>$1</s>")
            .replace(/\u0001(\d+)\u0002/g, (m, n) => kept[n])
    }).join("")
}
function html(t, c) {
    const out = [], l = t.replace(/\r/g, "").split("\n")
    let para = []
    const shut = () => { if (para.length) out.push(`<p style="margin:0 0 8px 0">${para.map(x => words(x, c)).join("<br>")}</p>`); para = [] }
    const cells = s => s.trim().replace(/^\||\|$/g, "").split("|").map(x => x.trim())
    for (let i = 0; i < l.length; i++) {
        const s = l[i]; let m
        if (m = s.match(/^\s*(```+|~~~+)/)) {
            shut(); const code = []
            while (++i < l.length && !l[i].trim().startsWith(m[1])) code.push(l[i])
            out.push(`<table width="100%" cellpadding="10" cellspacing="0" style="margin:0 0 8px 0" bgcolor="${c.box}"><tr><td><pre style="margin:0; white-space:pre-wrap">${esc(code.join("\n")) || "&nbsp;"}</pre></td></tr></table>`)
        }
        else if (!s.trim()) shut()
        else if (m = s.match(/^#{1,6}\s+(.*?)\s*#*$/)) { shut(); out.push(`<p style="margin:4px 0 6px 0; font-size:16px"><b>${words(m[1], c)}</b></p>`) }
        else if (/^\s*([-*_])(\s*\1){2,}\s*$/.test(s)) { shut(); out.push("<hr>") }
        else if (m = s.match(/^(\s*)([-*+]|\d+[.)])\s+(.*)$/)) { shut(); const d = Math.min(3, Math.floor(m[1].length / 2)); out.push(`<p style="margin:0 0 4px ${20 + d * 18}px; text-indent:-16px">${/\d/.test(m[2]) ? m[2] : "•"}&nbsp; ${words(m[3], c)}</p>`) }
        else if (s.includes("|") && /^\s*\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)*\|?\s*$/.test(l[i + 1] ?? "")) {
            shut(); const rows = [cells(s)]; i++
            while (i + 1 < l.length && l[i + 1].includes("|")) rows.push(cells(l[++i]))
            out.push(`<table cellpadding="6" cellspacing="1" style="margin:0 0 8px 0">${rows.map((r, n) => `<tr>${r.map(x => `<td bgcolor="${c.box}">${n ? words(x, c) : "<b>" + words(x, c) + "</b>"}</td>`).join("")}</tr>`).join("")}</table>`)
        }
        else para.push(s.replace(/^\s*>\s?/, ""))
    }
    shut(); return out.join("")
}
// край відповіді, яка ще друкується: останні літери проступають із тла. tones від найблідішого до майже повного
function fresh(h, tones) {
    const from = Math.max(0, h.length - 4000), cut = h.indexOf("<", from), at = from === 0 ? 0 : cut < 0 ? h.length : cut
    const bits = h.slice(at).match(/<[^>]*>|&[a-z]+;|[^<&]|&/gu) ?? [], step = 4
    let n = 0
    for (let i = bits.length - 1; i >= 0 && n < tones.length * step; i--) {
        if (bits[i][0] === "<" || bits[i] === "\n") continue
        bits[i] = `<span style="color:${tones[Math.floor(n++ / step)]}">${bits[i]}</span>`
    }
    return h.slice(0, at) + bits.join("")
}
// поки рядок друкується, розмітка в ньому ще не закрита: показуємо одразу так, як буде
function tidy(t) {
    if ((t.match(/^\s*(```|~~~)/gm) ?? []).length % 2) return t
    const i = t.lastIndexOf("\n") + 1
    let l = t.slice(i).replace(/!?\[([^\]]*)\]\([^)\s]*$/, "$1").replace(/!?\[([^\]]*)\]?$/, "$1")
    if ((l.match(/`/g) ?? []).length % 2) return t.slice(0, i) + (l.endsWith("`") ? l.slice(0, -1) : l + "`")
    if (/(^|[^*])\*$/.test(l)) l = l.slice(0, -1)
    if ((l.match(/\*\*/g) ?? []).length % 2) l = l.endsWith("**") ? l.slice(0, -2) : l.replace(/\s+$/, "") + "**"
    return t.slice(0, i) + l
}
