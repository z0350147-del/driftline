const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)]
const root = document.documentElement
const el = (tag, props = {}, ...kids) => { const e = document.createElement(tag); for (const k in props) k in e ? e[k] = props[k] : e.setAttribute(k, props[k]); e.append(...kids); return e }
const icon = d => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'); s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('class', 'ic'); s.setAttribute('aria-hidden', 'true'); const p = document.createElementNS('http://www.w3.org/2000/svg', 'path'); p.setAttribute('d', d); s.append(p); return s }
const mem = { get(k) { try { return localStorage.getItem('dl-' + k) } catch { return null } }, set(k, v) { try { localStorage.setItem('dl-' + k, v) } catch {} } }
const clamp = (v, a, b) => Math.min(b, Math.max(a, v))
root.classList.add('js')

/* ── мова ── */
let lang = new URLSearchParams(location.search).get('lang') || mem.get('lang') || 'en'
if (lang !== 'uk') lang = 'en'
const EN = {}
for (const n of $$('[data-i]')) EN[n.dataset.i] ??= n.textContent
for (const n of $$('[data-ia]')) EN[n.dataset.ia] ??= n.getAttribute('aria-label')
for (const n of $$('[data-iname]')) EN[n.dataset.iname] = n.dataset.name
EN.deskAlt = $('[data-ialt]').alt
const T = k => (lang === 'uk' && UK[k]) || EN[k] || k
const L = (en, uk) => lang === 'uk' ? uk : en
const redraw = []   // що перемалювати після зміни мови

function split(h) {
  const text = T(h.dataset.i); let n = 0
  h.replaceChildren(el('span', { className: 'vh', textContent: text }))
  const vis = el('span', { ariaHidden: 'true' })
  text.split(' ').forEach((w, i) => { if (i) vis.append(' '); vis.append(el('span', { className: 'w' }, ...[...w].map(c => { const s = el('span', { className: 'c', textContent: c }); s.style.setProperty('--n', n++); return s }))) })
  h.append(vis)
}
function setLang(l, save) {
  lang = l; root.lang = l
  if (save) { mem.set('lang', l); const u = new URL(location); u.searchParams.delete('lang'); history.replaceState(null, '', u) }
  for (const n of $$('[data-i]')) n.classList.contains('float') ? split(n) : n.textContent = T(n.dataset.i)
  for (const n of $$('[data-ia]')) n.setAttribute('aria-label', T(n.dataset.ia))
  $('[data-ialt]').alt = T('deskAlt')
  for (const b of $$('[data-lang]')) b.setAttribute('aria-pressed', b.dataset.lang === l)
  redraw.forEach(f => f())
}

/* ── рух і звук ── */
const lessMotion = matchMedia('(prefers-reduced-motion: reduce)')
let moving = mem.get('motion') ? mem.get('motion') === 'on' : !lessMotion.matches
let loud = mem.get('sound') !== 'off'
const loops = []    // те, що малюється щокадру
function setMoving(on) { moving = on; root.classList.toggle('still', !on); $('#motion').setAttribute('aria-checked', on); loops.forEach(l => l.wake()) }
$('#motion').onclick = () => { setMoving(!moving); mem.set('motion', moving ? 'on' : 'off'); play(moving ? 'on' : 'off') }
$('#sound').onclick = e => { loud = !loud; e.currentTarget.setAttribute('aria-checked', loud); mem.set('sound', loud ? 'on' : 'off'); play('on') }
$('#sound').setAttribute('aria-checked', loud)
const clips = {}
function play(n) { if (!loud) return; const a = clips[n] ??= new Audio(`snd/${n}.mp3`); a.volume = .6; a.currentTime = 0; a.play().catch(() => {}) }

// кадри йдуть лише коли елемент видно; без руху малюється один
function loop(node, draw) {
  let on = false, id = 0
  const tick = t => { id = 0; draw(t); if (on && moving && !document.hidden) id = requestAnimationFrame(tick) }
  const o = { wake() { if (!id && on) id = requestAnimationFrame(tick) } }
  new IntersectionObserver(([e]) => { on = e.isIntersecting; o.wake() }).observe(node)
  document.addEventListener('visibilitychange', o.wake); loops.push(o); return o
}
const seen = new IntersectionObserver(es => es.forEach(e => { if (!e.isIntersecting) return; e.target.classList.add('in'); seen.unobserve(e.target); if (e.target.id === 'board') setTimeout(() => e.target.classList.add('done'), 1500) }), { threshold: .25 })

/* ── острів ── */
const island = $('#island'), sections = $$('[data-name]')
const nameOf = s => s.dataset.iname ? T(s.dataset.iname) : 'Driftline'
let current = sections[0], evTimer = 0
function islandWidth() {
  const small = innerWidth <= 760
  let w = small ? 236 : 48 + sections.length * 24 + 100
  if (island.classList.contains('told')) w = Math.max(w, 130 + $('#evText').scrollWidth + $('#evRight').offsetWidth)
  if (island.classList.contains('open')) w = 620
  island.style.setProperty('--w', w + 'px')
}
function tell(d, text, right = '') {
  if (island.classList.contains('open')) return
  $('#evIcon').setAttribute('d', d); $('#evText').textContent = text; $('#evRight').textContent = right; $('#say').textContent = text + ' ' + right
  island.classList.remove('told'); void island.offsetWidth; island.classList.add('told'); islandWidth()
  clearTimeout(evTimer); evTimer = setTimeout(() => { island.classList.remove('told'); islandWidth() }, 2300)
}
function openMenu(on) {
  if (on === island.classList.contains('open')) return
  clearTimeout(evTimer); island.classList.remove('told'); island.classList.toggle('open', on)
  $('#toggle').setAttribute('aria-expanded', on); $('#menu').inert = !on; islandWidth(); play(on ? 'open' : 'close')
}
$('#toggle').onclick = () => openMenu(!island.classList.contains('open'))
document.addEventListener('pointerdown', e => { if (!island.contains(e.target)) openMenu(false) })
document.addEventListener('keydown', e => { if (e.key === 'Escape' && island.classList.contains('open')) { openMenu(false); $('#toggle').focus() } })
redraw.push(() => {
  $('#dots').replaceChildren(...sections.map(s => el('a', { href: '#' + s.id, ariaLabel: nameOf(s), title: nameOf(s) })))
  $('#links').replaceChildren(...sections.map(s => el('a', { href: '#' + s.id, textContent: nameOf(s), onclick: () => openMenu(false) })))
  mark()
})
function mark() {
  $('#here').textContent = nameOf(current)
  for (const a of $$('#dots a, #links a')) a.hash === '#' + current.id ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current')
}
let queued = false
function onScroll() {
  queued = false
  let c = sections[0]
  for (const s of sections) if (s.getBoundingClientRect().top < innerHeight * .45) c = s
  if (scrollY + innerHeight > root.scrollHeight - 4) c = sections.at(-1)
  if (c !== current) { current = c; mark() }
  $('#wgRead')?.update()
}
addEventListener('scroll', () => { if (!queued) { queued = true; requestAnimationFrame(onScroll) } }, { passive: true })
addEventListener('resize', islandWidth)
// Перехід до розділу не лишає його в адресі: інакше сайт наступного разу відкриється з середини
document.addEventListener('click', e => {
  const a = e.target.closest('a[href^="#"]')
  if (!a || e.button || e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return
  e.preventDefault(); location.replace(a.hash)
  history.replaceState(null, '', location.pathname + location.search)
})

/* ── теми ── */
const HOME = ['Driftline', '140f24', 'f1eafc', 'd3b0ff']
const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16) / 255)
const hex = c => '#' + c.map(v => Math.round(clamp(v, 0, 1) * 255).toString(16).padStart(2, '0')).join('')
const mix = (a, b, k) => a.map((v, i) => v + (b[i] - v) * k)
const lum = c => { const [r, g, b] = c.map(v => v <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4); return .2126 * r + .7152 * g + .0722 * b }
const ratio = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + .05) / (Math.min(x, y) + .05) }
const readable = (c, on, to, need) => { let k = 0; while (ratio(mix(c, to, k), on) < need && k < 1) k += .05; return mix(c, to, Math.min(k, 1)) }
// другий колір лого: поруч на колірному колі, як у Logo.qml
function neighbour([r, g, b]) {
  const M = Math.max(r, g, b), m = Math.min(r, g, b), l = (M + m) / 2, d = M - m, s = d ? d / (1 - Math.abs(2 * l - 1)) : 0
  let h = d ? (M === r ? ((g - b) / d + 6) % 6 : M === g ? (b - r) / d + 2 : (r - g) / d + 4) / 6 : 0
  h = (h + .86) % 1; const S = d ? Math.max(.55, s * .9) : 0, li = Math.max(.35, l * .72), f = n => { const k = (n + h * 12) % 12; return li - S * Math.min(li, 1 - li) * Math.max(-1, Math.min(k - 3, 9 - k, 1)) }
  return [f(0), f(8), f(4)]
}
let theme = HOME, scene = {}, accentRgb = rgb(HOME[3])
function paint(t) {
  theme = t
  const bg = rgb(t[1]), text = rgb(t[2]), ac = rgb(t[3]), light = lum(bg) > .35, end = light ? [0, 0, 0] : [1, 1, 1], black = [0, 0, 0], white = [1, 1, 1]
  const surface = mix(bg, text, .1), a2 = neighbour(ac), isl = readable(ac, black, white, 5), on = c => ratio(c, black) > ratio(c, white) ? '#000000' : '#ffffff'
  const body = readable(text, surface, end, 7)
  const set = { bg, text: body, accent: ac, accent2: a2, muted: readable(mix(body, bg, .32), surface, body, 4.8), ink: readable(ac, surface, end, 4.6), isl }
  for (const k in set) root.style.setProperty('--' + k, hex(set[k]))
  root.style.setProperty('--on', on(ac)); root.style.setProperty('--islon', on(isl)); root.style.colorScheme = light ? 'light' : 'dark'
  $('meta[name=theme-color]').content = hex(bg); accentRgb = ac
  scene = t === HOME
    ? { sky: rgb('0f0d2c'), glow: rgb('a3588c'), far: rgb('7d3c94'), near: rgb('2a1d66'), bg, disc: rgb('fff6ec'), stars: 1 }
    : light ? { sky: mix(bg, ac, .06), glow: mix(bg, ac, .42), far: mix(bg, ac, .6), near: mix(bg, ac, .28), bg, disc: white, stars: 0 }
    : { sky: mix(bg, black, .3), glow: mix(bg, ac, .58), far: mix(bg, mix(ac, a2, .4), .5), near: mix(bg, a2, .3), bg, disc: mix(white, ac, .1), stars: 1 }
  for (const b of $$('#chips button')) b.setAttribute('aria-pressed', b.textContent === t[0])
  loops.forEach(l => l.wake())
}
function useTheme(t, e) {
  const r = e?.currentTarget?.getBoundingClientRect(), key = !e?.clientX
  root.style.setProperty('--x', (key && r ? r.x + r.width / 2 : e?.clientX ?? innerWidth / 2) + 'px'); root.style.setProperty('--y', (key && r ? r.y + r.height / 2 : e?.clientY ?? 0) + 'px')
  mem.set('theme', t[0]); play('tick')
  const done = () => tell(PAL, t[0], '')
  if (document.startViewTransition && moving) document.startViewTransition(() => paint(t)).finished.then(done, done); else { paint(t); done() }
}
const PAL = 'M12 3 A9 9 0 1 0 12 21 C15 21 12 17 15 16 C18 15 21 17 21 12 A9 9 0 0 0 12 3 Z M7.5 11 H7.6 M10 7.5 H10.1 M15 8 H15.1'
const isLight = t => lum(rgb(t[1])) > .35
$('#chips').append(...DL.themes.map(t => { const b = el('button', { textContent: t[0], ariaPressed: 'false', onclick: e => useTheme(t, e) }); b.setAttribute('style', `--b:#${t[1]};--t:${hex(readable(rgb(t[2]), rgb(t[1]), isLight(t) ? [0, 0, 0] : [1, 1, 1], 4.6))};--a:#${t[3]}`); return b }))
for (const b of $$('#thFilter button')) b.onclick = () => {
  $$('#thFilter button').forEach(x => x.setAttribute('aria-pressed', x === b))
  Move.flip($('#chips'), () => { $$('#chips button').forEach((c, i) => c.hidden = b.dataset.f !== 'all' && isLight(DL.themes[i]) !== (b.dataset.f === 'light')); $('#chips').scrollLeft = 0 }); play('tick')
}
document.head.append(el('style', { textContent: '.chips button[hidden]{display:none}' }))
$('#thRandom').onclick = e => { const rest = DL.themes.filter(t => t !== theme), t = rest[Math.floor(Math.random() * rest.length)]; useTheme(t, e); const c = $$('#chips button')[DL.themes.indexOf(t)]; if (!c.hidden) $('#chips').scrollTo({ left: c.offsetLeft - $('#chips').offsetLeft - 200, behavior: moving ? 'smooth' : 'auto' }) }
$('#thReset').onclick = e => useTheme(HOME, e)

/* ── дюни ── */
const mouse = { x: .5, to: .5, push: 0, want: 0 }
function dunes(canvas, moon, tall, intro) {
  const gl = GL.make(canvas, GL.dunes)
  if (!gl) { canvas.style.background = 'url(img/wall.webp) center/cover'; return }
  const size = () => { const k = Math.min(devicePixelRatio || 1, 1.25); canvas.width = canvas.clientWidth * k; canvas.height = canvas.clientHeight * k }
  let start = 0, shown = { ...scene }
  const l = loop(canvas, now => {
    start ||= now
    const s = (now - start) / 1000, n = moving && !document.documentElement.classList.contains('came') ? 1 - (1 - clamp(s / 2.2, 0, 1)) ** 4 : 1, box = canvas.getBoundingClientRect()
    mouse.x += (mouse.to - mouse.x) * .06; mouse.push += (mouse.want - mouse.push) * .05
    shown = scene
    const wide = canvas.width > canvas.height
    gl.set('t', moving ? s + 20 : 20); gl.set('rise', intro ? n : 1); gl.set('drop', intro ? clamp(-box.top / box.height, 0, 1) : 0)
    gl.set('moon', ...(wide ? moon : tall)); gl.set('R', wide ? .105 : .055); gl.set('mouse', mouse.x, 0); gl.set('push', moving ? mouse.push : 0)
    for (const k of ['sky', 'glow', 'near', 'far', 'bg', 'disc']) gl.set(k, ...shown[k]); gl.set('stars', shown.stars)
    gl.draw()
  })
  new ResizeObserver(() => { size(); l.wake() }).observe(canvas); size()
}
addEventListener('pointermove', e => { mouse.to = e.clientX / innerWidth; mouse.want = e.pointerType === 'mouse' ? 1 : 0 }, { passive: true })

/* ── події острова ── */
const events = [
  ['Mouse', 'Мишка', 'M12 3 A6 6 0 0 1 18 9 V15 A6 6 0 0 1 6 15 V9 A6 6 0 0 1 12 3 Z M12 7 V10.5', 'plug', 'Mouse connected', 'Мишку підключено', 'USB'],
  ['Headphones', 'Навушники', 'M4 17 V12 A8 8 0 0 1 20 12 V17 M4 14 H7.5 V20 H4 Z M16.5 14 H20 V20 H16.5 Z', 'plug', 'Headphones connected', 'Навушники підключено', '80%'],
  ['Flash drive', 'Флешка', 'M7 9 H17 V21 H7 Z M9 9 V3 H15 V9 M11 6 H11.1 M13 6 H13.1', 'unplug', 'Flash drive disconnected', 'Флешку від’єднано', ''],
  ['Monitor', 'Монітор', 'M3 4 H21 V16 H3 Z M8 20 H16 M12 16 V20', 'plug', 'Monitor connected', 'Монітор підключено', '1080p'],
  ['Charger', 'Зарядка', 'M13 2 L5 14 H11 L10 22 L19 10 H13 Z', 'unplug', 'Charger disconnected', 'Від’єднано від зарядки', '64%'],
  ['Low battery', 'Мало заряду', 'M4 8 H18 V17 H4 Z M21 11 V14 M7 11 V14', 'low', 'Battery is low', 'Батарея сідає', '10%'],
  ['Volume', 'Гучність', 'M3 9 H7 L12 5 V19 L7 15 H3 Z M15.5 9 Q17.5 12 15.5 15 M18.5 6.5 Q22.5 12 18.5 17.5', 'tick', 'Volume', 'Гучність', '70%'],
  ['Lock', 'Блокування', 'M6 11 H18 V21 H6 Z M8.5 11 V7.5 A3.5 3.5 0 0 1 15.5 7.5 V11', 'lock', 'Locked', 'Заблоковано', ''],
  ['Unlock', 'Розблокувати', 'M6 11 H18 V21 H6 Z M8.5 11 V7.5 A3.5 3.5 0 0 1 15 6', 'unlock', 'Welcome back', 'З поверненням', '']]
redraw.push(() => $('#events').replaceChildren(...events.map(v => el('button', { onclick: () => { play(v[3]); tell(v[2], L(v[4], v[5]), v[6]) } }, icon(v[2]), L(v[0], v[1])))))

/* ── вкладки: стрілки, Home, End ── */
function tabs(box, names, pick, active, id) {
  const go = (i, focus) => { [...box.children].forEach((b, n) => { b.setAttribute('aria-selected', n === i); b.tabIndex = n === i ? 0 : -1 }); if (focus) box.children[i].focus(); pick(i) }
  box.replaceChildren(...names.map((n, i) => { const b = el('button', { textContent: n, id: id + i, onclick: () => { go(i); play('tick') } }); b.setAttribute('role', 'tab'); return b }))
  box.onkeydown = e => { const i = [...box.children].indexOf(document.activeElement), n = names.length, j = { ArrowRight: (i + 1) % n, ArrowLeft: (i + n - 1) % n, Home: 0, End: n - 1 }[e.key]; if (j !== undefined) { e.preventDefault(); go(j, true) } }
  go(active)
}

/* ── шпалери ── */
const fx = [['Dissolve', 'Розчин'], ['Zoom', 'Зум'], ['Circle', 'Коло'], ['Curtain', 'Штора'], ['Slide', 'Зсув'], ['Rise', 'Підйом'], ['Tide', 'Приплив'], ['Ripple', 'Крапля'], ['Smoke', 'Дим'], ['Blinds', 'Стрічки'], ['Mosaic', 'Мозаїка']]
let mode = 6, runWall = () => {}
redraw.push(() => $('#fx').replaceChildren(...fx.map((f, i) => el('button', { textContent: L(...f), ariaPressed: String(i === mode), onclick: e => { mode = i; [...$('#fx').children].forEach((b, n) => b.setAttribute('aria-pressed', n === i)); play('tick'); runWall(.5, .5) } }))))
{
  const c = $('#wallCanvas'), gl = GL.make(c, GL.wall)
  const plain = () => { $('#wall').style.cssText = 'aspect-ratio:16/9;background:url(img/wall.webp) center/cover'; c.hidden = true }
  if (!gl) plain()
  else {
    const g = gl.g, files = ['wall', 'wall-dawn', 'wall-sea'], tex = []
    const load = n => new Promise((ok, no) => { const m = new Image(); m.onload = () => { const t = g.createTexture(); g.bindTexture(g.TEXTURE_2D, t); g.texImage2D(g.TEXTURE_2D, 0, g.RGB, g.RGB, g.UNSIGNED_BYTE, m); for (const [k, v] of [[g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE], [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE], [g.TEXTURE_MIN_FILTER, g.LINEAR]]) g.texParameteri(g.TEXTURE_2D, k, v); ok(t) }; m.onerror = no; m.src = `img/${n}.webp` })
    let at = 0, id = 0, first = true
    const show = (a, b, p) => { g.activeTexture(g.TEXTURE0); g.bindTexture(g.TEXTURE_2D, tex[a]); g.activeTexture(g.TEXTURE1); g.bindTexture(g.TEXTURE_2D, tex[b]); gl.set('p', p); gl.draw() }
    Promise.all(files.map(load)).then(ts => {
      tex.push(...ts); g.uniform1i(g.getUniformLocation(gl.pr, 'a'), 0); g.uniform1i(g.getUniformLocation(gl.pr, 'b'), 1); show(0, 0, 0)
      runWall = (x, y) => {
        const from = at, to = at = (at + 1) % tex.length, t0 = performance.now(), ms = 1400
        cancelAnimationFrame(id); gl.set('mode', mode); gl.set('origin', x, y); gl.set('seed', Math.random() * 10); gl.set('accent', ...accentRgb)
        if (!moving) return show(from, to, 1)
        const step = now => { const k = clamp((now - t0) / ms, 0, 1), p = k < .5 ? 4 * k ** 3 : 1 - (2 - 2 * k) ** 3 / 2; show(from, to, p); if (k < 1) id = requestAnimationFrame(step) }
        id = requestAnimationFrame(step)
      }
      new IntersectionObserver(([e]) => { if (e.isIntersecting && first && moving) { first = false; runWall(.65, .35) } }, { threshold: .6 }).observe(c)
    }).catch(plain)
    $('#wall').onclick = e => { const r = c.getBoundingClientRect(); e.clientX ? runWall((e.clientX - r.x) / r.width, (e.clientY - r.y) / r.height) : runWall(.5, .5) }
  }
}

/* ── віджети ── */
const board = $('#board'), GRID = 20
const two = n => String(n).padStart(2, '0')
const loc = () => lang === 'uk' ? 'uk-UA' : 'en-GB'
const wavy = (R, a, n) => { let d = ''; for (let i = 0; i <= 240; i++) { const t = i / 240 * Math.PI * 2 - Math.PI / 2, r = R + a * Math.cos(n * t); d += (i ? 'L' : 'M') + (r * Math.cos(t)).toFixed(2) + ' ' + (r * Math.sin(t)).toFixed(2) } return d }
const kinds = {
  clock: { at: [.5, .06, .5], w: 270, h: 270, round: 1, name: ['Clock', 'Годинник'], html: `<div class="ticks" style="--r:118px">${Array.from({ length: 60 }, (_, i) => `<i style="--k:${i}"></i>`).join('')}</div><div class="mid"><b style="font-size:3.6rem"></b><small></small></div>`, tick(n, d) { n.querySelector('b').textContent = two(d.getHours()) + ':' + two(d.getMinutes()); n.querySelector('small').textContent = d.toLocaleDateString(loc(), { weekday: 'short', day: 'numeric', month: 'short' }); n.querySelectorAll('i').forEach((t, i) => t.classList.toggle('on', i <= d.getSeconds())) } },
  read: { at: [.05, .08], w: 160, h: 160, round: 1, id: 'wgRead', name: ['Page read', 'Прочитано'], html: '<div class="water"><div><svg viewBox="0 0 200 12" preserveAspectRatio="none"><path fill="#d3b0ff" d="M0 6q12.500-10 25 0t25 0t25 0t25 0t25 0t25 0t25 0t25 0V12H0Z"/></svg></div></div><div class="mid"><b></b><small></small></div>', init(n) { n.update = () => { const v = clamp(scrollY / (root.scrollHeight - innerHeight), 0, 1); n.style.setProperty('--v', v); n.querySelector('b').textContent = Math.round(v * 100) + '%'; const wet = v > .5; n.querySelector('.mid').style.color = wet ? '#140f24' : ''; n.querySelector('small').style.color = v > .4 ? '#140f24' : '' }; n.update() }, tick(n) { n.querySelector('small').textContent = L('Page read', 'Прочитано') } },
  day: { at: [.05, .44], w: 160, h: 160, name: ['Day', 'День'], html: `<svg width="136" height="136" viewBox="-68 -68 136 136" fill="none" stroke-width="8" stroke-linecap="round"><path stroke="#d3b0ff" opacity=".2" d="${wavy(56, 3.4, 12)}"/><path class="p" stroke="#d3b0ff" pathLength="100" d="${wavy(56, 3.4, 12)}"/></svg><div class="mid"><b></b><small></small></div>`, tick(n, d) { const v = (d.getHours() * 60 + d.getMinutes()) / 14.4; n.querySelector('.p').setAttribute('stroke-dasharray', v + ' 200'); n.querySelector('b').textContent = Math.floor(v) + '%'; n.querySelector('small').textContent = L('of today', 'дня') } },
  cal: { at: [.96, .06, 1], w: 250, h: 270, name: ['Calendar', 'Календар'], html: '<div class="cal"><strong></strong><div></div></div>', tick(n, d) { const key = d.toDateString() + lang; if (n.key === key) return; n.key = key; const y = d.getFullYear(), m = d.getMonth(), t = d.toLocaleDateString(loc(), { month: 'long' }); n.querySelector('strong').textContent = t[0].toUpperCase() + t.slice(1) + ' ' + y; const g = n.querySelector('.cal div'), pad = (new Date(y, m, 1).getDay() + 6) % 7; g.replaceChildren(...Array.from({ length: 7 }, (_, i) => el('em', { textContent: new Date(2024, 0, 1 + i).toLocaleDateString(loc(), { weekday: 'short' }).slice(0, 2) })), ...Array.from({ length: pad }, () => el('span')), ...Array.from({ length: new Date(y, m + 1, 0).getDate() }, (_, i) => el('span', { textContent: i + 1, className: i + 1 === d.getDate() ? 'now' : '' }))) } },
  play: { at: [.05, .94, 0, 1], w: 290, h: 116, name: ['Player', 'Плеєр'], html: `<div class="play"><div class="art"></div><div><strong></strong><br><small>Driftline</small><div class="bars">${Array.from({ length: 13 }, (_, i) => `<i style="--k:${i * 1.7 % 5}"></i>`).join('')}</div></div></div>`, tick(n) { n.querySelector('strong').textContent = L('Tide', 'Течія') } },
  flip: { at: [.5, .94, .5, 1], w: 248, h: 108, name: ['Flip clock', 'Табло'], html: '<div class="flip"><span></span><span></span><span></span><span></span></div>', tick(n, d) { [...(two(d.getHours()) + two(d.getMinutes()))].forEach((c, i) => { const s = n.querySelectorAll('span')[i]; if (s.textContent !== c) { s.textContent = c; s.classList.remove('go'); void s.offsetWidth; s.classList.add('go') } }) } },
  logo: { at: [.96, .94, 1, 1], w: 190, h: 180, name: ['Logo', 'Лого'], html: '<div class="brand" style="display:grid;justify-items:center"><svg class="logo" viewBox="0 0 100 100"><use href="#logo"/></svg>driftline</div>', tick() {} }
}
const small = { clock: [.5, 20, .5], read: [0, 310], day: [1, 310, 1], play: [.5, 490, .5] }
const wgs = Object.entries(kinds).map(([k, o], i) => {
  const n = el('div', { className: 'wg' + (o.round ? ' round' : ''), innerHTML: o.html, tabIndex: 0, id: o.id || '' }); n.setAttribute('role', 'group'); n.style.cssText = `width:${o.w}px;height:${o.h}px;--i:${i}`
  const w = { k, o, n, x: 0, y: 0 }
  w.put = (x, y, snap) => { if (snap) { x = Math.round(x / GRID) * GRID; y = Math.round(y / GRID) * GRID } w.x = clamp(x, 0, Math.max(0, board.clientWidth - o.w)); w.y = clamp(y, 0, Math.max(0, board.clientHeight - o.h)); n.style.setProperty('--x', w.x + 'px'); n.style.setProperty('--y', w.y + 'px') }
  n.onpointerdown = e => {
    if (e.button) return
    n.setPointerCapture(e.pointerId); const dx = e.clientX - w.x, dy = e.clientY - w.y; n.classList.add('drag'); board.classList.add('moving')
    n.onpointermove = m => w.put(m.clientX - dx, m.clientY - dy)
    n.onpointerup = n.onpointercancel = () => { n.onpointermove = n.onpointerup = n.onpointercancel = null; n.classList.remove('drag'); board.classList.remove('moving'); w.put(w.x, w.y, true); play('tick') }
  }
  n.onkeydown = e => { const d = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[e.key]; if (d) { e.preventDefault(); w.put(w.x + d[0] * GRID, w.y + d[1] * GRID, true) } }
  board.append(n); return w
})
let boardW = 0
function arrange() {
  const W = board.clientWidth, H = board.clientHeight, tight = W < 900
  for (const w of wgs) {
    if (tight) { const s = small[w.k]; w.n.hidden = !s; w.n.style.display = s ? '' : 'none'; if (s) { const pad = 16, room = W - 2 * pad - w.o.w; w.put(pad + room * s[0], s[1]) } }
    else { w.n.style.display = ''; const [x, y, ax = 0, ay = 0] = w.o.at; w.put(W * x - w.o.w * ax, H * y - w.o.h * ay, true) }
  }
}
$('#wiReset').onclick = () => { arrange(); play('tick') }
new ResizeObserver(() => { if (board.clientWidth !== boardW) { boardW = board.clientWidth; arrange() } }).observe(board)
for (const w of wgs) w.o.init?.(w.n)
function second() { const d = new Date(); $('#time').textContent = two(d.getHours()) + ':' + two(d.getMinutes()); $('#time').dateTime = $('#time').textContent; for (const w of wgs) w.o.tick(w.n, d) }
redraw.push(() => { for (const w of wgs) w.n.setAttribute('aria-label', L(w.o.name[0] + ' widget, arrows move it', w.o.name[1] + ', віджет, стрілки рухають')); second() })
setInterval(() => { if (!document.hidden) second() }, 1000)

/* ── скріни ── */
const shots = [
  ['desk', 'Desktop', 'Робочий стіл', 'A huge Thursday and three small cards over a purple lake', 'Великий день тижня й три картки на тлі фіолетового озера'],
  ['shot-newyear', 'New Year', 'Новий рік', 'Golden 2027 with snow and a wreath, fireworks and confetti at midnight', 'Опівночі: золотий 2027 у снігу з вінком, салют і конфеті'],
  ['shot-festive', 'Festive desktop', 'Святковий вигляд', 'Festive desktop: snowy village, string lights and golden widgets', 'Святковий вигляд: засніжене село, гірлянда й золоті віджети'],
  ['shot-side', 'AI on the side', 'ШІ збоку', 'The AI chat at the left edge asks to run a command', 'Чат ШІ біля лівого краю питає дозвіл на команду'],
  ['shot-board', 'Dot board', 'Табло', 'Clock, date, memory and music as black dot panels', 'Час, дата, пам’ять і музика на чорних панелях із крапок'],
  ['shot-shapes', 'Shapes', 'Фігури', 'Clock, date, weather and player as colourful shapes over a forest', 'Час, дата, погода й плеєр кольоровими фігурами на тлі лісу'],
  ['shot-menu', 'Menu', 'Меню', 'The island opened into quick settings, player and system meters', 'Острів розгорнуто: швидкі налаштування, плеєр і датчики'],
  ['shot-notes', 'Notes', 'Нотатки', 'Notes tab with a to-do list', 'Вкладка нотаток зі списком справ'],
  ['shot-themes', 'Themes', 'Теми', 'Themes page and eight colours taken from the wallpaper', 'Сторінка тем і вісім кольорів зі шпалер'],
  ['shot-ai', 'AI settings', 'Налаштування ШІ', 'Where the AI lives, its permissions and voice', 'Де живе ШІ, його дозволи й голос']]
let shot = 0
redraw.push(() => tabs($('#shTabs'), shots.map(s => L(s[1], s[2])), i => {
  const s = shots[i], im = $('#shImg'), src = `img/${s[0]}.webp`; $('#shPanel').setAttribute('aria-labelledby', 'sht' + i); im.alt = L(s[3], s[4])
  if (i === shot) return
  const dir = i > shot ? 1 : -1; shot = i; const n = new Image(); n.src = src; n.decode().catch(() => {}).then(() => { if (shot !== i) return; Move.slide($('#shPanel'), dir, () => { im.src = src }) })
}, shot, 'sht'))

/* ── еквалайзер ── */
const freq = ['31', '63', '125', '250', '500', '1k', '2k', '4k', '8k', '16k']
const presets = [['Flat', 'Рівно', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]], ['Bass', 'Бас', [7, 8, 6, 3, 0, 0, 0, 0, 0, 0]], ['Treble', 'Верхи', [0, 0, 0, 0, 0, 1, 2, 4, 5, 5]], ['Vocal', 'Вокал', [-2, -2, -1, 1, 3, 4, 3, 1, 0, -1]], ['Pop', 'Поп', [-1, 0, 2, 3, 4, 3, 1, 0, -1, -1]], ['Rock', 'Рок', [4, 3, 2, 0, -1, 0, 2, 3, 4, 4]], ['Jazz', 'Джаз', [3, 2, 1, 2, -1, -1, 0, 1, 2, 3]], ['Classical', 'Класика', [3, 3, 2, 1, 0, 0, 0, 1, 2, 3]]]
let gains = [...presets[5][2]], shownG = gains.map(() => 0), preset = 5
const sliders = freq.map((f, i) => { const r = el('input', { type: 'range', min: -12, max: 12, step: .5, value: gains[i], name: 'eq' + f, autocomplete: 'off' }); r.setAttribute('aria-label', f + ' Hz'); r.setAttribute('aria-orientation', 'vertical'); r.oninput = () => setGain(i, +r.value); $('#bands').append(el('label', {}, r, el('span', { textContent: f }))); return r })
// лінія йде за пальцем одразу, а до набору пливе
function setGain(i, v) { gains[i] = shownG[i] = v; preset = -1; markPreset(); curve(); eqLoop.wake() }
function setPreset(i) { preset = i; gains = [...presets[i][2]]; markPreset(); if (!moving) { shownG = [...gains]; curve() } eqLoop.wake() }
const markPreset = () => [...$('#presets').children].forEach((b, i) => b.setAttribute('aria-pressed', i === preset))
redraw.push(() => { $('#presets').replaceChildren(...presets.map((p, i) => el('button', { textContent: L(p[0], p[1]), onclick: () => { setPreset(i); play('tick') } }))); markPreset() })
// повзунок ходить від 12 до 278 з 290: лінія має йти точно через нього
const yOf = g => (145 - g / 12 * 133) / 290 * 300
function curve() {
  const p = shownG.map((g, i) => [50 + i * 100, yOf(g)]); let d = `M0 ${p[0][1]} L${p[0]}`
  for (let i = 1; i < 10; i++) { const m = (p[i - 1][0] + p[i][0]) / 2; d += ` C${m} ${p[i - 1][1]} ${m} ${p[i][1]} ${p[i]}` }
  d += ` L1000 ${p[9][1]}`; $('#curveLine').setAttribute('d', d); $('#curveFill').setAttribute('d', d + ' V300 H0 Z')
  shownG.forEach((g, i) => { if (+sliders[i].value !== g) sliders[i].value = g })
}
const viz = $('#viz'), vc = viz.getContext('2d')
const eqLoop = loop($('.eq'), t => {
  let live = false
  shownG = shownG.map((g, i) => { const n = moving ? g + (gains[i] - g) * .14 : gains[i]; if (Math.abs(n - gains[i]) > .02) { live = true; return n } if (g !== gains[i]) live = true; return gains[i] })
  if (live || !$('#curveLine').hasAttribute('d') || !moving) curve()
  const W = viz.width = viz.clientWidth, H = viz.height = viz.clientHeight, n = Math.max(24, Math.floor(W / 18)), s = moving ? t / 1000 : 3
  vc.fillStyle = getComputedStyle(root).getPropertyValue('--accent')
  for (let i = 0; i < n; i++) {
    const f = i / (n - 1) * 9, a = Math.floor(f), g = shownG[a] + (shownG[Math.min(9, a + 1)] - shownG[a]) * (f - a)
    const beat = .5 + .5 * Math.sin(s * 5.2 + i * .1), v = (.13 + .1 * Math.sin(s * 3.1 + i * .9) + .09 * Math.sin(s * 4.7 - i * 1.7) + .09 * beat * Math.exp(-f * .4)) * 10 ** (g / 26)
    const h = Math.max(6, clamp(v, 0, .8) * H); vc.beginPath(); vc.roundRect(i * W / n + 4, H - h, W / n - 8, h + 10, 5); vc.fill()
  }
})

/* ── знімок ── */
{
  const shot = $('#shot'), sel = $('#sel'), box = { x: .27, y: .06, w: .46, h: .5 }
  const draw = () => { const W = shot.clientWidth, H = shot.clientHeight; sel.style.transform = `translate(${box.x * W}px,${box.y * H}px)`; sel.style.width = box.w * W + 'px'; sel.style.height = box.h * H + 'px'; $('#size').textContent = `${Math.round(box.w * 1920)} × ${Math.round(box.h * 1080)}` }
  const fit = () => { box.w = clamp(box.w, .06, 1); box.h = clamp(box.h, .08, 1); box.x = clamp(box.x, 0, 1 - box.w); box.y = clamp(box.y, 0, 1 - box.h); draw() }
  new ResizeObserver(draw).observe(shot)
  shot.onpointerdown = e => {
    if (e.button || e.target.closest('button')) return
    const r = shot.getBoundingClientRect(), at = m => [clamp((m.clientX - r.x) / r.width, 0, 1), clamp((m.clientY - r.y) / r.height, 0, 1)], [sx, sy] = at(e), old = { ...box }
    const corner = [...sel.querySelectorAll('i')].indexOf(e.target), inside = e.target === sel || e.target === $('#size')
    const ax = corner >= 0 ? (corner % 2 ? old.x : old.x + old.w) : sx, ay = corner >= 0 ? (corner > 1 ? old.y : old.y + old.h) : sy
    shot.setPointerCapture(e.pointerId)
    shot.onpointermove = m => { const [x, y] = at(m)
      if (inside) { box.x = old.x + x - sx; box.y = old.y + y - sy; fit() }
      else if (Math.abs(x - ax) > .02 || Math.abs(y - ay) > .02) { box.x = Math.min(x, ax); box.y = Math.min(y, ay); box.w = Math.abs(x - ax); box.h = Math.abs(y - ay); draw() } }
    shot.onpointerup = shot.onpointercancel = () => { shot.onpointermove = shot.onpointerup = shot.onpointercancel = null; fit() }
  }
  sel.onkeydown = e => { const d = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[e.key]; if (!d) return; e.preventDefault(); if (e.shiftKey) { box.w += d[0] * .02; box.h += d[1] * .02 } else { box.x += d[0] * .02; box.y += d[1] * .02 } fit() }
  $('#snap').onclick = () => {
    play('shot'); tell('M5 12.5 L10 17.5 L19 7', L('Screenshot copied', 'Скріншот скопійовано'), $('#size').textContent)
    if (!moving) return
    const W = shot.clientWidth, H = shot.clientHeight, w = box.w * W, h = box.h * H, k = Math.min(W * .24 / w, H * .34 / h), f = $('#fly')
    Object.assign(f.style, { width: w + 'px', height: h + 'px', backgroundSize: `${W}px ${H}px`, backgroundPosition: `${-box.x * W}px ${-box.y * H}px` })
    $('#flash').animate([{ opacity: .85 }, { opacity: 0 }], { duration: 380, easing: 'ease-out' })
    const a = `translate(${box.x * W}px,${box.y * H}px) scale(1)`, b = `translate(${W - w * k - 20}px,${H - h * k - 20}px) scale(${k})`
    f.getAnimations().forEach(x => x.cancel())
    f.animate([{ transform: a, opacity: 1, easing: 'cubic-bezier(.77,0,.175,1)' }, { transform: b, opacity: 1, offset: .3 }, { transform: b, opacity: 1, offset: .88 }, { transform: `translate(${W + 20}px,${H - h * k - 20}px) scale(${k})`, opacity: 0 }], { duration: 2700 })
  }
}

/* ── клавіші ── */
const rows = [
  [['Escape', 'Esc'], ...[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(n => ['F' + n]), ['Print', 'Print'], ['Delete', 'Del']],
  [['Backquote', '`'], ...'1234567890'.split('').map(c => [c]), ['Minus', '-'], ['Equal', '='], ['Backspace', '⌫', 1.8]],
  [['Tab', 'Tab', 1.5], ...'QWERTYUIOP'.split('').map(c => [c]), ['BracketLeft', '['], ['BracketRight', ']'], ['Backslash', '\\', 1.3]],
  [['CapsLock', 'Caps', 1.8], ...'ASDFGHJKL'.split('').map(c => [c]), ['Semicolon', ';'], ['Quote', "'"], ['Return', 'Enter', 2]],
  [['SHIFT', 'Shift', 2.3], ...'ZXCVBNM'.split('').map(c => [c]), ['comma', ','], ['Period', '.'], ['Slash', '/'], ['ShiftRight', 'Shift', 1.4], ['↑']],
  [['CTRL', 'Ctrl', 1.4], ['SUPER', 'Super', 1.4], ['ALT', 'Alt', 1.4], ['SPACE', '', 6.6], ['AltRight', 'Alt', 1.2], ['ControlRight', 'Ctrl', 1.2], ['←'], ['↓'], ['→']]]
const caps = {}; let kn = 0
$('#keyboard').append(...rows.map(r => el('div', {}, ...r.map(([id, label, f]) => { const k = caps[id] = el('kbd', { textContent: label ?? id }); k.style.cssText = `--n:${kn++};--f:${f || 1}`; return k }))))
const light = s => { const on = new Set(); for (const p of (s || '').split(/ \+ | /)) if (caps[p]) on.add(p); if (/1 … 0/.test(s)) '1234567890'.split('').forEach(c => on.add(c)); for (const k in caps) caps[k].classList.toggle('on', on.has(k)) }
let topic = 0, line = 0
redraw.push(() => tabs($('#keTabs'), DL.guide[lang].map(c => c.title), i => {
  const draw = () => {
  if (i !== topic) line = 0; topic = i; const c = DL.guide[lang][i]; $('#keTip').textContent = c.tip; $('#kePanel').setAttribute('aria-labelledby', 'ket' + i)
  const items = c.rows.map((r, n) => { const pick = () => { line = n; items.forEach((x, m) => x.firstChild.setAttribute('aria-pressed', m === n)); light(r.k) }; const b = el('button', { onclick: () => { pick(); play('tick') }, onfocus: pick }, el('span', {}, el('strong', { textContent: r.t }), el('small', { textContent: r.d })), el('span', { className: 'k', textContent: [r.k?.replace(/comma/g, ',').replace(/SPACE/g, 'Space').replace('Return', 'Enter'), r.m].filter(Boolean).join(' + ') })); b.onpointerenter = e => { if (e.pointerType === 'mouse') pick() }; return el('li', {}, b) })
  $('#keList').replaceChildren(...items); items.forEach((x, m) => x.firstChild.setAttribute('aria-pressed', m === line)); light(c.rows[line].k)
  }
  i === topic ? draw() : Move.slide($('#kePanel'), i > topic ? 1 : -1, draw)
}, topic, 'ket'))
// справжня клавіатура теж засвічується
const codeOf = e => ({ Space: 'SPACE', ShiftLeft: 'SHIFT', ControlLeft: 'CTRL', AltLeft: 'ALT', MetaLeft: 'SUPER', MetaRight: 'SUPER', Enter: 'Return', Comma: 'comma', PrintScreen: 'Print', ArrowUp: '↑', ArrowDown: '↓', ArrowLeft: '←', ArrowRight: '→' })[e.code] ?? e.code.replace(/^(Key|Digit)/, '')
let keysVisible = false
new IntersectionObserver(([e]) => keysVisible = e.isIntersecting).observe($('#keyboard'))
addEventListener('keydown', e => { if (keysVisible) caps[codeOf(e)]?.classList.add('on') }); addEventListener('keyup', e => { const k = caps[codeOf(e)]; if (keysVisible && k) setTimeout(() => k.classList.remove('on'), 90) })

/* ── копіювання команд ── */
for (const b of $$('.copy')) b.onclick = async () => {
  try { await navigator.clipboard.writeText(b.parentNode.querySelector('code').textContent) } catch { const r = document.createRange(); r.selectNodeContents(b.parentNode.querySelector('code')); getSelection().removeAllRanges(); getSelection().addRange(r); tell('M8 5 H5 V21 H19 V5 H16 M8 3 H16 V7 H8 Z', L('Selected, press Ctrl+C', 'Виділено, натисни Ctrl+C')); return }
  b.classList.add('ok'); Move.label(b, L('Copied', 'Скопійовано')); play('tick'); tell('M8 5 H5 V21 H19 V5 H16 M8 3 H16 V7 H8 Z', L('Copied', 'Скопійовано')); setTimeout(() => { b.classList.remove('ok'); Move.label(b, T('copy')) }, 1600)
}

/* ── версії: знімок у data.js, далі свіже з GitHub ── */
let releases = DL.releases
function news() {
  $('#releases').replaceChildren(...releases.map(r => {
    const body = String(r.body || ''), parts = {}; let k = 'en'
    for (const l of body.split('\n')) { const h = l.match(/^##\s*(.+)/); if (h) k = /укра/i.test(h[1]) ? 'uk' : 'en'; else (parts[k] ??= []).push(l) }
    const ls = (parts[lang] || parts.en || []).map(l => l.replace(/\*\*|`/g, '').trim()).filter(Boolean), li = ls.filter(l => /^[-*] /.test(l)), p = ls.filter(l => !/^[-*] /.test(l)), right = el('div')
    if (li.length) right.append(el('ul', {}, ...li.map(l => el('li', { textContent: l.slice(2) })))); for (const x of p) { const q = el('p', { textContent: x }); if (li.length) q.style.marginTop = '14px'; right.append(q) }
    const d = new Date(r.published_at)
    return el('article', { className: 'rel' }, el('div', {}, el('h3', {}, el('a', { href: /^https:\/\/github\.com\//.test(r.html_url) ? r.html_url : '#news', textContent: r.name || r.tag_name })), el('time', { dateTime: r.published_at, textContent: d.toLocaleDateString(loc(), { day: 'numeric', month: 'long', year: 'numeric' }) })), right)
  }))
  $('#ver').textContent = releases[0].name || releases[0].tag_name
}
redraw.push(news)
new IntersectionObserver((es, o) => { if (es[0].isIntersecting) { o.disconnect(); fetch('https://api.github.com/repos/z0350147-del/driftline/releases?per_page=10').then(r => r.ok ? r.json() : null).then(j => { if (Array.isArray(j) && j.length) { releases = j.filter(r => !r.draft && !r.prerelease); news() } }).catch(() => {}) } }, { rootMargin: '600px' }).observe($('#news'))


/* ── старт ── */
for (const b of $$('[data-lang]')) b.onclick = () => { if (b.dataset.lang === lang) return; play('tick'); Move.soft(() => setLang(b.dataset.lang, true)) }
paint(DL.themes.find(t => t[0] === mem.get('theme')) || HOME)
setMoving(moving); setLang(lang); islandWidth(); onScroll()
dunes($('#scene'), [.78, .32], [.8, .145], true); dunes($('#scene2'), [.5, .6], [.5, .66], false)
for (const n of [...$$('.float'), board, $('#keyboard')]) seen.observe(n)
for (const b of $$('.seg')) Move.watch(b, '[aria-pressed=true]')
for (const [b, s] of [['#shTabs', 'selected'], ['#keTabs', 'selected'], ['#fx', 'pressed'], ['#presets', 'pressed']]) Move.watch($(b), `button[aria-${s}=true]`, true)
