'use strict'
// Спільнота без власного сервера: кожен присет це відкрита заявка з міткою look у репозиторії Driftline, лайк це 👍 під нею.
// Текст від людей іде лише через textContent, картинки лише з GitHub
const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)]
const mem = { get(k) { try { return localStorage.getItem('dl-' + k) } catch { return null } }, set(k, v) { try { v === null ? localStorage.removeItem('dl-' + k) : localStorage.setItem('dl-' + k, v) } catch {} } }
let lang = mem.get('lang') === 'uk' ? 'uk' : 'en'
const T = (k, o = {}) => WORDS[k][lang === 'uk' ? 1 : 0].replace(/\{(\w+)\}/g, (_, n) => o[n])
const svg = d => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'), p = document.createElementNS(s.namespaceURI, 'path'); s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('aria-hidden', 'true'); p.setAttribute('d', d); s.append(p); return s }
const TALK = 'M4 5h16v11H10l-4 4v-4H4Z'
const HEART = 'M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7a4.3 4.3 0 0 1 7.5 2.8C19.5 15.4 12 20 12 20Z'
const el = (t, c, x) => { const e = document.createElement(t); if (c) e.className = c; if (x !== undefined) e.textContent = x; return e }
let tt; const toast = k => { const t = $('#toast'); t.textContent = T(k); try { t.hidePopover() } catch {} try { t.showPopover() } catch {} clearTimeout(tt); tt = setTimeout(() => { try { t.hidePopover() } catch {} }, 2600) }
const num = n => new Intl.NumberFormat(lang === 'uk' ? 'uk-UA' : 'en-GB', { notation: n > 9999 ? 'compact' : 'standard' }).format(n)
const say = (t, n) => String(t ?? '').replace(/[<>\x00-\x1f\u200b-\u200f\u2028-\u202e\u2066-\u2069]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, n)
const LOGIN = /^[a-z\d](?:-?[a-z\d]){0,38}$/i

// ── звідки беремо ──
let repo = 'z0350147-del/driftline', login = '', all = null, me = mem.get('me') || '', key = mem.get('key') || ''
if (!LOGIN.test(me) || !/^gh[a-z]_\w{20,255}$/.test(key)) me = key = ''
const hub = () => 'https://github.com/' + repo
// поля форми: «### Назва», під нею відповідь; перший такий заголовок і є справжній
function parts(body) { const o = {}, l = body.replace(/\r/g, '').split(/^### (.+?)[ \t]*$/m); for (let i = 1; i < l.length; i += 2) { const k = l[i].trim(); if (!(k in o)) o[k] = l[i + 1].trim() === '_No response_' ? '' : l[i + 1].trim() } return o }
// картинки: вкладення GitHub, свої з цього ж репозиторію або ще тепла, яку репозиторій за хвилину забере до себе
const pic = t => /https:\/\/(?:github\.com\/user-attachments\/assets\/[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}|raw\.githubusercontent\.com\/z0350147-del\/driftline\/[0-9a-f]{40}\/(?:shot|wall)\.jpg|driftline-login\.driftline-shell\.workers\.dev\/f\/[0-9a-f]{32}\.jpg)(?![\w.])/.exec(t || '')?.[0] ?? ''
const tagsOf = t => [...new Set(String(t ?? '').toLowerCase().split(/[\s,#;]+/).filter(x => /^[\p{L}\p{N}][\p{L}\p{N}-]{1,19}$/u.test(x)))].slice(0, 6)
// головний колір вигляду → один із восьми кружечків
function hueOf(c) { const [r, g, b] = [0, 2, 4].map(i => parseInt(c.slice(i, i + 2), 16) / 255), x = Math.max(r, g, b), d = x - Math.min(r, g, b); if (d < 0.13) return 7; const h = ((x === r ? (g - b) / d : x === g ? 2 + (b - r) / d : 4 + (r - g) / d) * 60 + 360) % 360; return h < 16 ? 0 : h < 42 ? 1 : h < 68 ? 2 : h < 168 ? 3 : h < 244 ? 4 : h < 288 ? 5 : h < 342 ? 6 : 0 }
const head_ = () => ({ accept: 'application/vnd.github+json', ...key && { authorization: 'Bearer ' + key } })
async function read(i) {
  const p = parts(i.body || ''), r = await decode(p['Look code'] || ''), shot = pic(p['Screenshot of the desktop']); if (!r || !shot) return null
  return { id: String(i.number), title: say(i.title, 32) || 'Driftline', tags: tagsOf(p.Tags), hue: hueOf(r.o.c[0]), talk: +i.comments || 0, about: (p.Description || '').replace(/!?\[[^\]]*\]\([^)]*\)|<[^>]*>/g, '').trim().slice(0, 300), code: r.code, shot, wall: pic(p.Wallpaper), name: say(p['Wallpaper name'], 40) || say(i.title, 40), likes: i.likes, fans: i.fans, by: i.user.login, at: Date.parse(i.created_at) }
}
// наживо з GitHub (60 запитів за годину на людину), тому пам'ятаємо пару хвилин. Хто саме лайкнув, знає список, який репозиторій складає сам
async function live() {
  try { const s = JSON.parse(sessionStorage.getItem('dl-looks')); if (Date.now() - s.t < 120000) return s.l } catch {}
  const out = []
  for (let p = 1; p < 11; p++) {
    const r = await fetch(`https://api.github.com/repos/${repo}/issues?state=open&labels=look&per_page=100&page=${p}`, { headers: head_(), signal: AbortSignal.timeout(12000) })
    if (r.status === 401 && key) { leaveMe(); return live() }
    if (!r.ok) throw Object.assign(new Error(), { busy: r.status === 403 || r.status === 429 })
    const l = await r.json(); out.push(...l.filter(i => !i.pull_request).map(i => ({ number: i.number, title: i.title, body: i.body, created_at: i.created_at, user: { login: i.user.login }, comments: i.comments, likes: i.reactions['+1'] }))); if (l.length < 100) break
  }
  try { sessionStorage.setItem('dl-looks', JSON.stringify({ t: Date.now(), l: out })) } catch {}
  return out
}
const saved = () => fetch(`https://raw.githubusercontent.com/${repo}/looks-data/looks.json`, { signal: AbortSignal.timeout(4000) }).then(r => r.ok ? r.json() : [])
// наші присети лежать поруч, тому показуємо їх одразу, не чекаючи на GitHub
let pre = null
const starters = () => pre ??= fetch('starter/list.json').then(r => r.json()).then(l => Promise.all(l.map(async x => ({ ...x, r: await decode(x.code) })))).then(l => l.filter(x => x.r).map(x => ({ tags: x.tags ?? [], hue: hueOf(x.r.o.c[0]), talk: 0, id: x.wall.replace('-wall.jpg', ''), title: x.title, about: x.about, uk: x.about_uk, code: x.code, shot: 'starter/' + x.shot, wall: 'starter/' + x.wall, name: x.wall_name, likes: 0, fans: [], by: '', at: 0 }))).catch(() => [])
// щойно опублікований GitHub покаже в списку за хвилину, а тут він одразу
const warm = l => { let w = []; try { w = JSON.parse(mem.get('new')) ?? [] } catch {} const k = w.filter(i => Date.now() - Date.parse(i.created_at) < 9e5 && !l.some(x => x.number === i.number)); if (k.length !== w.length) mem.set('new', k.length ? JSON.stringify(k) : null); return k }
async function fetchAll() {
  const [a, b, c] = await Promise.allSettled([live().then(l => [...warm(l), ...l]), saved(), starters()])
  const fans = new Map((b.value ?? []).map(i => [i.number, i.fans])), raw = a.value ?? b.value ?? []
  const people = (await Promise.all(raw.map(i => read({ ...i, fans: fans.get(i.number) ?? [] }).catch(() => null)))).filter(Boolean)
  const ours = c.value ?? []
  if (a.status === 'rejected' && b.status === 'rejected' && !ours.length) throw a.reason
  return { list: [...people, ...ours], short: a.status === 'rejected' && !(b.value ?? []).length ? a.reason.busy ? 'busy' : 'down' : '' }
}

// ── мої лайки: одразу тут, а на GitHub це 👍 під заявкою ──
let hearts = {}; try { hearts = JSON.parse(mem.get('hearts')) ?? {} } catch {}
const same_ = (a, b) => a.toLowerCase() === b.toLowerCase(), mine = l => me && same_(l.by, me)
const was = l => l.fans.some(f => same_(f, me)), liked = l => !!me && !!l.by && (hearts[l.id] ?? was(l))
async function toggle(l) {
  if (!me) return signIn()
  const on = !liked(l), put = v => { hearts[l.id] = v; l.likes = Math.max(0, l.likes + (v ? 1 : -1)); mem.set('hearts', JSON.stringify(hearts)); paintHearts(l) }; put(on)
  const u = `https://api.github.com/repos/${repo}/issues/${l.id}/reactions`, ask = async (u, o = {}) => { const r = await fetch(u, { ...o, headers: head_() }); if (!r.ok) throw r; return r }
  try {
    if (on) await ask(u, { method: 'POST', body: '{"content":"+1"}' })
    else for (let p = 1; p < 11; p++) { const x = await (await ask(`${u}?content=%2B1&per_page=100&page=${p}`)).json(), m = x.find(r => r.user && same_(r.user.login, me)); if (m) { await ask(u + '/' + m.id, { method: 'DELETE' }); break } if (x.length < 100) break }
    try { sessionStorage.removeItem('dl-looks') } catch {}
  } catch (e) { put(!on); if (e.status === 401) { leaveMe(); signIn() } else toast('likeBad') }
}
const drawn = new Map()          // присет → його сердечка на сторінці
function paintHearts(l) { for (const h of drawn.get(l.id) ?? []) heart(l, h) }

// ── стрічка ──
let base = [], tab = 'all', sort = 'hot', find = '', tag = '', hue = -1, allTags = false, shown = 0, short = ''
const PAGE = 24, DAY = 864e5, fresh = l => l.at && Date.now() - l.at < 4 * DAY
const face = l => l.by ? `https://github.com/${encodeURIComponent(l.by)}.png?size=64` : '../favicon.svg'
function heart(l, h = el('button', 'heart')) {
  if (!drawn.has(l.id)) drawn.set(l.id, new Set()); drawn.get(l.id).add(h)
  h.type = 'button'; if (!h.firstChild) h.append(svg(HEART), el('span')); const nm = h.lastChild, v = num(l.likes); if (nm.textContent !== v) { const up = l.likes > (h._n ?? l.likes) ? 1 : -1, same = h._l === l.id; nm.textContent = v; if (same) Move.fade(nm, up * 12) } h._n = l.likes; h._l = l.id; h.setAttribute('aria-pressed', liked(l)); h.setAttribute('aria-label', T('likes') + ': ' + l.likes); h.hidden = !l.by; h.onclick = () => toggle(l); return h
}
const img = (src, n) => { const i = el('img'); i.alt = ''; i.width = i.height = n; i.loading = 'lazy'; i.src = src; i.onerror = () => { i.onerror = null; i.src = '../favicon.svg' }; return i }
const chip = (t, n) => { const b = el('button', 'tag'); b.append(el('span', '', t)); b.type = 'button'; if (n) b.append(el('i', '', num(n))); b.onclick = () => { tag = tag === t ? '' : t; if ($('#look').open) $('#look').close(); tab === 'all' ? load() : location.hash = '' }; return b }
function person(by, l = { by }) { const b = el('button', 'author'); b.type = 'button'; b.append(img(face(l), 28), el('span', '', by || T('ours'))); b.onclick = () => byAuthor(by); return b }
function byAuthor(by) { find = by || 'Driftline'; $('#find').value = find; tag = ''; hue = -1; if (sort === 'who') sort = 'hot'; sorts(); tab === 'all' ? load() : location.hash = '' }
let cards = new WeakMap(), lookOf = new WeakMap()
function card(l) {
  const old = cards.get(l); if (old) { const h = old.querySelector('.heart'); if (h) heart(l, h); return old }
  const c = el('article', 'card'), b = el('button', 'pic'), i = el('img'), n = el('div', 'nums'), m = el('div', 'meta'), t = el('div', 'tags')
  i.loading = 'lazy'; i.alt = l.title; i.src = l.shot; i.onerror = () => { i.onerror = null; i.src = '../favicon.svg' }; b.append(i); b.onclick = () => { location.hash = 'look=' + l.id }
  if (l.by) { const s = el('a', 'say', num(l.talk)); s.prepend(svg(TALK)); s.href = `${hub()}/issues/${l.id}`; s.target = '_blank'; s.rel = 'noopener'; s.setAttribute('aria-label', T('talk') + ': ' + l.talk); n.append(heart(l), s) }
  m.append(person(l.by, l), n); t.append(...l.tags.map(x => chip(x))); c.append(b, el('h3', '', l.title), m, t); if (fresh(l)) c.append(el('span', 'flag', T('fresh'))); cards.set(l, c); lookOf.set(c, l); return c
}
function note(k, b, act) { const n = $('#note'), had = !n.hidden; n.hidden = !k; if (!k) return; if (!had && !sliding) Move.fade(n); n.firstElementChild.textContent = T(k); n.lastElementChild.hidden = !b; if (b) { n.lastElementChild.textContent = T(b); n.lastElementChild.onclick = act } }
let sliding = false
const flow = fn => sliding ? fn() : Move.flip($('#grid'), fn, { ghosts: true, real: c => !c.matches('.sk') })
let getting = null
const ready = () => all ? Promise.resolve() : getting ??= fetchAll().then(r => { all = r.list; short = r.short }).finally(() => { getting = null })
async function load() {
  const grid = $('#grid'), t = tab; note(); $('#more').hidden = true; $('#side').hidden = true; shown = 0
  if (tab !== 'all' && !me) { grid.replaceChildren(); return note('needLogin', 'login', signIn) }
  if (!all && !lookOf.has(grid.firstElementChild)) grid.replaceChildren(...Array.from({ length: 8 }, () => el('div', 'card sk')))
  const wait = all ? null : ready(); wait?.catch(() => {})
  if (!all && t === 'all') { const o = await starters(); if (!all && t === tab && o.length) { all = o; flow(() => { grid.replaceChildren(); drawn.clear(); filters(); more() }); all = null } }
  try { await wait } catch (e) { grid.replaceChildren(); return note(e?.busy ? 'busy' : 'down', 'again', load) }
  if (t !== tab) return
  if (shown && all.length === shown && all.every(l => !l.by)) { if (short) note(short, 'again', () => { all = null; load() }); return }
  flow(() => { grid.replaceChildren(); drawn.clear(); note(); shown = 0; filters(); side(); more() })
}
// тренд: лайки й розмови, що з часом важать менше
const heat = l => (l.likes + l.talk * 0.5 + 1) / Math.pow((Date.now() - l.at) / DAY + 2, 0.9)
const ORDER = { hot: (a, b) => heat(b) - heat(a), likes: (a, b) => b.likes - a.likes || b.at - a.at, new: (a, b) => b.at - a.at }
function pickList() {
  const f = find.trim().toLowerCase(), has = x => x.toLowerCase().includes(f)
  return (all ?? base).filter(l => tab === 'mine' ? mine(l) : tab === 'liked' ? liked(l) : (!f || has(l.title) || has(l.by || 'Driftline') || l.tags.some(has)) && (!tag || l.tags.includes(tag)) && (hue < 0 || l.hue === hue)).sort(ORDER[sort] ?? ORDER.hot)
}
function authors() {
  const m = new Map(); for (const l of pickList()) { const k = l.by.toLowerCase(), a = m.get(k) ?? { by: l.by, n: 0, likes: 0 }; a.n++; a.likes += l.likes; m.set(k, a) }
  return [...m.values()].sort((a, b) => b.likes - a.likes || b.n - a.n).map(a => { const b = el('button', 'person'), s = el('span'); s.append(el('b', '', a.by || T('ours')), el('span', '', T('count', { n: num(a.n) }) + (a.by ? `, ${T('likes').toLowerCase()}: ${num(a.likes)}` : ''))); b.append(img(face(a), 56), s); b.onclick = () => byAuthor(a.by); return b })
}
function filters() {
  base = all ?? base; const n = new Map(); for (const l of base) for (const t of l.tags) n.set(t, (n.get(t) ?? 0) + 1)
  const l = [...n].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])), top = allTags ? l : l.slice(0, 10); if (tag && !top.some(x => x[0] === tag)) top.unshift([tag, n.get(tag) ?? 0])
  for (const x of [...$('#tags').children]) if (!x.matches('.pill')) x.remove()
  $('#tags').append(...top.map(([t, c]) => { const b = chip(t, c); b.setAttribute('aria-pressed', t === tag); return b }))
  if (!allTags && l.length > 10) { const b = el('button', 'tag'); b.append(el('span', '', T('allTags'))); b.type = 'button'; b.onclick = () => { allTags = true; const s = $('.shelf'), y = s.getBoundingClientRect().top; Move.flip($('#tags'), filters, { real: c => !c.matches('.pill') }); if (!Move.off()) s.animate([{ transform: `translateY(${y - s.getBoundingClientRect().top}px)` }, { transform: 'none' }], { duration: 340, easing: 'cubic-bezier(.3,.05,.1,1)' }) }; $('#tags').append(b) }
  const hs = $('#hues'); if (!hs.children.length) hs.append(...Array.from({ length: 8 }, (_, i) => { const b = el('button', 'h' + i); b.type = 'button'; b.onclick = () => { hue = hue === i ? -1 : i; load() }; return b }))
  ;[...hs.children].forEach((b, i) => { b.title = T('c' + i); b.setAttribute('aria-label', T('c' + i)); b.setAttribute('aria-pressed', i === hue) })
}
// збоку нові й ще не помічені; поки присетів мало, вони й так усі на видноті
function side() {
  const l = tab === 'all' && sort !== 'who' && all.length > 16 ? all.filter(l => l.by && l.likes < 5).sort(ORDER.new).slice(0, 6) : []; $('#side').hidden = l.length < 3
  $('#side').lastElementChild.replaceChildren(...l.map(l => { const b = el('button', 'mini'), s = el('span'); b.type = 'button'; s.append(el('b', '', l.title), el('span', '', l.by)); b.append(img(l.shot, 112), s); b.onclick = () => { location.hash = 'look=' + l.id }; return b }))
}
function more() {
  if (tab === 'all' && sort === 'who') { const a = authors(); $('#grid').append(...a); shown = a.length; $('#more').hidden = true; if (!a.length) note('emptyFind', 'clear', clear); return }
  const l = pickList(), part = l.slice(shown, shown + PAGE); $('#grid').append(...part.map(card)); shown += part.length; $('#more').hidden = shown >= l.length
  const filt = find || tag || hue >= 0
  if (!l.length) tab === 'liked' ? note('emptyLiked') : tab === 'all' && filt ? note('emptyFind', 'clear', clear) : note(tab === 'mine' ? 'emptyMine' : 'empty', 'publish', () => { location.hash = 'new' })
  else if (short && tab === 'all') note(short, 'again', () => { all = null; load() })
}
function clear() { find = tag = ''; hue = -1; $('#find').value = ''; load() }

// ── один присет ──
let now = null
const fname = n => 'Driftline_' + (n.normalize('NFC').replace(/[^\p{L}\p{N}]+/gu, '_').replace(/^_+|_+$/g, '').slice(0, 40) || 'wallpaper')
async function showLook(id) {
  let l = (all ?? await starters()).find(x => x.id === id)
  if (!l) { try { await ready() } catch { toast('down'); return leave() } l = all.find(x => x.id === id) } if (!l) { toast('gone'); return leave() }
  if (location.hash !== '#look=' + id) return
  now = l; $('#lShot').src = l.shot; $('#lShot').alt = l.title; $('#lTitle').textContent = l.title; $('#lAbout').textContent = lang === 'uk' && l.uk || l.about; $('#lTags').replaceChildren(...l.tags.map(x => chip(x))); $('#lHint').textContent = ''
  const a = $('#look .by a'); a.textContent = l.by || T('ours'); a.href = l.by ? 'https://github.com/' + encodeURIComponent(l.by) : '../'; $('#look .by img').src = l.by ? `https://github.com/${encodeURIComponent(l.by)}.png?size=48` : '../favicon.svg'
  const w = $('#lWall'); w.hidden = !l.wall; if (l.wall) { w.href = l.wall; w.title = fname(l.name); w.download = l.by ? '' : fname(l.name) + '.jpg' }
  $('#lReport').hidden = !l.by; $('#lReport').href = `${hub()}/issues/${l.id}`; heart(l, $('#lHeart'))
  if ($('#look').open) return
  try { await $('#lShot').decode() } catch {} if (now !== l || $('#look').open) return
  morph(l, () => { if (now !== l || $('#look').open) return; $('#look').showModal(); $('#look').scrollTop = 0 }, true)
}
// картка розкривається у вікно зі свого місця й туди ж повертається
function morph(l, fn, opening) {
  const p = cards.get(l)?.querySelector('.pic'), r = p?.isConnected && p.getBoundingClientRect(), s = $('#lShot')
  if (!document.startViewTransition || Move.off() || !r || r.bottom < 0 || r.top > innerHeight) { const d = $('#look'); d.classList.remove('grow'); if (opening || Move.off()) return fn(); d.animate([{}, { opacity: 0, transform: 'translateY(12px) scale(.98)' }], { duration: 160, easing: 'ease-out' }).finished.then(fn, fn); return }
  const [a, b] = opening ? [p, s] : [s, p]; a.style.viewTransitionName = 'shot'; $('#look').classList.add('grow')
  const t = document.startViewTransition(() => { a.style.viewTransitionName = ''; fn(); b.style.viewTransitionName = 'shot' }), end = () => { p.style.viewTransitionName = s.style.viewTransitionName = '' }
  t.ready.catch(() => {}); t.finished.then(end, end)
}
const shut = () => { const d = $('#look'); if (d.open) return now ? morph(now, () => d.close()) : d.close(); if (now) { now = null; if (location.hash.startsWith('#look=')) leave() } }
// порожній # кидає сторінку нагору, тому адресу без нього міняємо тихо: після картки лишаєшся там, де був
const leave = () => { if (tab !== 'all') return void (location.hash = tab); history.pushState(null, '', location.pathname + location.search); route() }
async function copy(t, k = 'copied', box = $('#look')) { try { await navigator.clipboard.writeText(t) } catch { const a = el('textarea'); a.value = t; box.append(a); a.select(); document.execCommand('copy'); a.remove() } toast(k) }
$('#lUse').onclick = () => { $('#lHint').textContent = T('useHint'); location.href = 'driftline://look/' + now.id }
$('#lCode').onclick = () => copy(now.code)
$('#lShare').onclick = () => copy(location.origin + location.pathname + '#look=' + now.id)
$('#lClose').onclick = shut; $('#look').oncancel = e => { if (e.target === e.currentTarget) { e.preventDefault(); shut() } }
$('#look').onclick = e => { if (e.target === e.currentTarget) shut() }
$('#look').onclose = () => { now = null; if (location.hash.startsWith('#look=')) leave() }

// ── вхід через GitHub: маленький сервер міняє дозвіл на ключ, бо сторінці GitHub його не дає ──
// ключ лежить у цьому браузері й пускає лише до заявок Driftline
function signIn() {
  if (!login) return toast('noLogin')
  const s = [...crypto.getRandomValues(new Uint8Array(16))].map(x => x.toString(16).padStart(2, '0')).join(''); mem.set('back', JSON.stringify({ s, h: location.hash === '#new' && $('#fCode').value.length < 9000 ? '#new=' + $('#fCode').value.trim() : location.hash, t: Date.now() })); location.href = login + '/login?state=' + s
}
async function arrive() {
  const q = new URLSearchParams(location.hash.slice(1)); if (!q.has('in') && !q.has('no')) return
  let b = null; try { b = JSON.parse(mem.get('back')) } catch {} mem.set('back', null)
  history.replaceState(null, '', location.pathname + (b && !/[?&#]in=/.test(b.h) ? b.h : ''))
  const k = q.get('in') ?? ''
  // відповідь лише на наш власний запит: чужим посиланням у чужий акаунт не занесе
  if (!b || b.s !== q.get('state') || Date.now() - b.t > 900000 || !/^gh[a-z]_\w{20,255}$/.test(k)) return toast('badLogin')
  try { const r = await fetch('https://api.github.com/user', { headers: { authorization: 'Bearer ' + k } }), u = await r.json(); if (!r.ok || !LOGIN.test(u.login)) throw 0; me = u.login; key = k; hearts = {}; mem.set('hearts', null); mem.set('me', me); mem.set('key', k) } catch { toast('badLogin') }
}
function leaveMe(tell = false) { if (tell && login && key) fetch(login + '/out', { method: 'POST', body: key, keepalive: true }).catch(() => {}); me = key = ''; hearts = {}; for (const k of ['me', 'key', 'hearts']) mem.set(k, null); paintMe(); formMode() }
function paintMe() { $('#login').hidden = !!me; $('#me').hidden = $('#logout').hidden = !me; if (me) { $('#me img').src = `https://github.com/${me}.png?size=72`; $('#me span').textContent = me; $('#me').href = 'https://github.com/' + me } }

// ── публікація: перевіряємо тут, а входить і підтверджує людина на GitHub ──
const wallHint = () => { const v = $('#fWall').value.trim(); $('#wallHint').textContent = v ? T('savedAs', { n: fname(v) }) : '' }
const bad = k => { $('#formBad').textContent = k ? T(k) : ''; if (k) Move.fade($('#formBad')) }
async function decode(t) {
  const m = /driftline1:([A-Za-z0-9_-]{20,19980})/.exec(t); if (!m) return null
  try {
    const s = new Blob([Uint8Array.from(atob(m[1].replace(/-/g, '+').replace(/_/g, '/')), c => c.charCodeAt(0))]).stream().pipeThrough(new DecompressionStream('deflate')).getReader(), d = new TextDecoder(); let x = '', n = 0
    for (;;) { const { value, done } = await s.read(); if (done) break; if ((n += value.length) > 200000) { s.cancel(); return null } x += d.decode(value, { stream: true }) }
    const o = JSON.parse(x); return Array.isArray(o.c) && o.c.length === 3 && o.c.every(c => /^[0-9a-f]{6}$/i.test(c)) && Array.isArray(o.desk) ? { code: m[0], o } : null
  } catch { return null }
}
async function codeHint() {
  const v = $('#fCode').value, r = v.trim() ? await decode(v) : null, h = $('#codeHint'); if (v !== $('#fCode').value) return; h.replaceChildren()
  if (!v.trim()) return; if (!r) return h.append(T('codeBad'))
  for (const c of r.o.c) { const i = el('i'); i.style.background = '#' + c; h.append(i) } h.append(T('codeOk', { n: r.o.desk.length }) + (r.o.lock ? T('codeLock') : ''))
  if (!$('#fTitle').value && typeof r.o.name === 'string') $('#fTitle').value = say(r.o.name, 32)
}
// ── теги: вибираємо кнопками, свій можна дописати ──
const TAGS = ['minimal', 'dark', 'light', 'night', 'nature', 'winter', 'forest', 'sea', 'city', 'space', 'music', 'anime', 'games', 'neon', 'retro', 'clock']
let picked = [], extra = []
function paintTags() {
  const box = $('#fTags'), full = picked.length > 5
  const own = el('input', 'tag add'); own.maxLength = 20; own.placeholder = T('ownTag'); own.setAttribute('aria-label', T('ownTagA')); own.disabled = full; own.autocomplete = 'off'
  const put = () => { const t = tagsOf(own.value).filter(x => !picked.includes(x)).slice(0, 6 - picked.length); if (!own.value.trim()) return; own.value = ''; if (!t.length) return; extra.push(...t.filter(x => !TAGS.includes(x) && !extra.includes(x))); picked.push(...t); paintTags(); $('#fTags .add').focus() }
  own.onkeydown = e => { if (e.key === 'Enter' || e.key === ',' || e.key === ' ') { e.preventDefault(); put() } }; own.onblur = () => { if (own.isConnected) put() }
  const old = new Map([...box.querySelectorAll('button')].map(b => [b.textContent, b]))
  const l = [...TAGS, ...extra].map(t => { const b = old.get(t) ?? el('button', 'tag', t), on = picked.includes(t); b.type = 'button'; b.setAttribute('aria-pressed', on); b.disabled = full && !on; b.onclick = () => { picked = on ? picked.filter(x => x !== t) : [...picked, t]; paintTags() }; return b })
  // кнопки лишаємо ті самі: фокус і плавний колір не губляться
  l.forEach((b, i) => { if (box.children[i] !== b) box.insertBefore(b, box.children[i] ?? null) }); for (const x of [...box.children].slice(l.length)) x.remove(); box.append(own)
  $('#tagsN').textContent = T('tagsN', { n: picked.length })
}

// ── файли: картинку стискаємо тут, заразом із неї зникає все приховане, як-от місце зйомки ──
const files = { shot: null, wall: null }
const size = n => n < 1e6 ? Math.max(1, Math.round(n / 1000)) + (lang === 'uk' ? ' КБ' : ' KB') : (n / 1e6).toFixed(1).replace('.', lang === 'uk' ? ',' : '.') + (lang === 'uk' ? ' МБ' : ' MB')
async function squeeze(f, most, q) {
  const b = await createImageBitmap(f), k = Math.min(1, most / Math.max(b.width, b.height)), c = el('canvas'); c.width = Math.max(1, Math.round(b.width * k)); c.height = Math.max(1, Math.round(b.height * k))
  const x = c.getContext('2d'); x.fillStyle = '#000'; x.fillRect(0, 0, c.width, c.height); x.imageSmoothingQuality = 'high'; x.drawImage(b, 0, 0, c.width, c.height); b.close()
  const out = await new Promise(r => c.toBlob(r, 'image/jpeg', q)); if (!out) throw 0; return { blob: out, w: c.width, h: c.height }
}
function attach(box, kind, most, q) {
  const inp = box.querySelector('input'), pick = box.querySelector('.pick'), got = box.querySelector('.got'), img = got.querySelector('img'); let turn = 0
  const clear = () => { turn++; files[kind] = null; inp.value = ''; if (img.src.startsWith('blob:')) URL.revokeObjectURL(img.src); img.removeAttribute('src'); got.hidden = true; pick.hidden = false; if (kind === 'wall') { $('#fWall').value = ''; $('#wallL').hidden = true; wallHint() } }
  const take = async f => {
    if (!f) return; bad(); const n = ++turn; if (f.size > 4e7) { inp.value = ''; return bad('eBig') }
    pick.classList.add('busy'); let r = null; try { r = await squeeze(f, most, q) } catch {} pick.classList.remove('busy'); if (n !== turn) return
    if (!r) { inp.value = ''; return bad('ePic') }
    if (img.src.startsWith('blob:')) URL.revokeObjectURL(img.src)
    files[kind] = r.blob; img.src = URL.createObjectURL(r.blob); got.querySelector('b').textContent = f.name; got.querySelector('span').textContent = `${r.w}×${r.h}, ${size(r.blob.size)}`; pick.hidden = true; got.hidden = false; Move.fade(got)
    if (kind === 'wall') { $('#wallL').hidden = false; if (!$('#fWall').value) $('#fWall').value = say(f.name.replace(/\.\w+$/, '').replace(/[_\s-]+/g, ' ').replace(/^driftline /i, ''), 40); wallHint() }
  }
  inp.onchange = () => take(inp.files[0]); got.querySelector('.drop').onclick = () => { clear(); Move.fade(pick); inp.focus() }
  // файл можна й перетягнути
  box.ondragover = e => { if ([...e.dataTransfer.types].includes('Files')) { e.preventDefault(); pick.classList.add('over') } }; box.ondragleave = e => { if (!box.contains(e.relatedTarget)) pick.classList.remove('over') }
  box.ondrop = e => { if (!e.dataTransfer.files.length) return; e.preventDefault(); pick.classList.remove('over'); take(e.dataTransfer.files[0]) }
  return clear
}
const clears = [attach($('#aShot'), 'shot', 1920, .86), attach($('#aWall'), 'wall', 3840, .92)]
addEventListener('dragover', e => { if (!$('#make').hidden) e.preventDefault() }); addEventListener('drop', e => { if (!$('#make').hidden) e.preventDefault() })

// чи вміє сервер входу приймати файли. Якщо ні, людина додає картинки вже на GitHub, як раніше
let box = null, sending = false
const canFiles = () => !login ? Promise.resolve(false) : box ??= fetch(login + '/files', { signal: AbortSignal.timeout(6000) }).then(async r => r.ok && await r.text() === 'yes').catch(() => { box = null; return false })
let direct = false
async function formMode() {
  direct = await canFiles(); const f = $('#form'), inn = direct && !me
  $('#files').hidden = !direct || inn; $('#ownL').hidden = !direct || inn; $('#inHint').hidden = !inn; $('#wallL').hidden = direct && !files.wall;
  f.querySelectorAll('.how li').forEach((e, i) => { e.dataset.i = (direct ? 's' : 'st') + (i + 1); e.textContent = T(e.dataset.i) }); const b = $('#send'); b.dataset.i = sending ? 'sending' : !direct ? 'go' : inn ? 'sendIn' : 'send'; b.textContent = T(b.dataset.i); paintTags()
}
const draft = { save() { try { sessionStorage.setItem('dl-draft', JSON.stringify([$('#fTitle').value, $('#fAbout').value, picked, extra])) } catch {} }, load() { try { const d = JSON.parse(sessionStorage.getItem('dl-draft')); sessionStorage.removeItem('dl-draft'); if (d) { $('#fTitle').value = d[0]; $('#fAbout').value = d[1]; picked = tagsOf(d[2].join(' ')); extra = tagsOf(d[3].join(' ')) } } catch {} } }

async function upload(blob) {
  const r = await fetch(login + '/file', { method: 'POST', headers: { authorization: 'Bearer ' + key, 'content-type': 'image/jpeg' }, body: blob, signal: AbortSignal.timeout(180000) }); if (!r.ok) throw r
  const u = (await r.json()).url; if (pic(u) !== u) throw 0; return u
}
$('#form').onsubmit = async e => {
  e.preventDefault(); if (sending) return; if (!direct) return viaHub()
  if (!me) { draft.save(); return signIn() }
  const v = k => $('#' + k).value.trim(), title = v('fTitle').replace(/\s+/g, ' '), about = v('fAbout').replace(/^#+\s*/gm, ''), wn = v('fWall').replace(/[\s/\\<>]+/g, ' ').trim(); bad()
  if (title.length < 2 || /[<>]/.test(title)) return bad('eTitle'); if (/[<>]/.test(about)) return bad('eAbout'); if (!v('fCode')) return bad('eCode')
  const r = await decode(v('fCode')); if (!r) return bad('codeBad'); if (!files.shot) return bad('eShot'); if (!$('#fOwn').checked) return bad('eOwn')
  sending = true; $('#send').disabled = true; formMode(); Move.fade($('#send'))
  try {
    const [shot, wall] = await Promise.all([upload(files.shot), files.wall && upload(files.wall)]), no = '_No response_'
    const body = [['Look code', '```text\n' + r.code + '\n```'], ['Screenshot of the desktop', `![](${shot})`], ['Wallpaper', wall ? `![](${wall})` : no], ['Wallpaper name', wall && wn || no], ['Description', about || no], ['Tags', picked.join(', ') || no], ['Rights', '- [x] The pictures are mine or free to share']].map(p => `### ${p[0]}\n\n${p[1]}`).join('\n\n')
    const q = await fetch(`https://api.github.com/repos/${repo}/issues`, { method: 'POST', headers: head_(), body: JSON.stringify({ title, body }), signal: AbortSignal.timeout(20000) }); if (!q.ok) throw q
    const i = await q.json(); let w = []; try { w = JSON.parse(mem.get('new')) ?? [] } catch {} mem.set('new', JSON.stringify([{ number: i.number, title: i.title, body: i.body, created_at: i.created_at, user: { login: i.user.login }, comments: 0, likes: 0 }, ...w].slice(0, 5)))
    try { sessionStorage.removeItem('dl-looks') } catch {} all = null; $('#form').reset(); picked = []; for (const c of clears) c(); codeHint(); toast('sent'); location.hash = 'mine'
  } catch (e) { if (e.status === 401) { draft.save(); leaveMe(); signIn() } else bad(e.status === 429 ? 'eMany' : 'eSend') }
  sending = false; $('#send').disabled = false; formMode()
}
// запасний шлях: форма на GitHub
async function viaHub() {
  const v = k => $('#' + k).value.trim(), title = v('fTitle').replace(/\s+/g, ' '), about = v('fAbout'), wn = v('fWall').replace(/[\s/\\<>]+/g, ' ').trim(); bad()
  if (title.length < 2 || /[<>]/.test(title)) return bad('eTitle'); if (/[<>]/.test(about)) return bad('eAbout'); if (!v('fCode')) return bad('eCode')
  // вікно відкриваємо одразу: після очікування браузер його заблокував би
  const w = window.open('about:blank', '_blank'), r = await decode(v('fCode')); if (!r) { w?.close(); return bad('codeBad') }
  const q = new URLSearchParams({ template: 'look.yml', title }); if (about) q.set('about', about); if (picked.length) q.set('tags', picked.join(', ')); if (wn) q.set('wall_name', wn)
  // дуже довгих адрес GitHub не приймає
  if ((q + r.code).length > 7000) await copy(r.code, 'goLong', document.body); else q.set('code', r.code)
  const u = `${hub()}/issues/new?${q}`; try { sessionStorage.removeItem('dl-looks') } catch {} all = null
  if (w) { w.opener = null; w.location.replace(u) } else location.href = u
}
$('#form').oninput = () => { if ($('#formBad').textContent) bad() }
$('#fCode').oninput = codeHint; $('#fWall').oninput = wallHint

// ── адреси й мова ──
// розділи стоять поруч, як столи: вліво або вправо залежно від того, куди натиснули
const ROW = ['all', 'liked', 'mine', 'new'], place = h => h.startsWith('new') ? 'new' : h === 'liked' || h === 'mine' ? h : 'all'
let view = ''
function route() {
  const h = location.hash.slice(1); if (h.startsWith('look=')) { view ||= tab; return show() }
  const k = place(h), from = view; view = k; if (!from || from === k || Move.off() || !document.startViewTransition || $('#look').open) return show()
  const main = $('#main'), root = document.documentElement, top = main.getBoundingClientRect().top; sliding = true; root.dataset.way = ROW.indexOf(k) > ROW.indexOf(from) ? 'next' : 'prev'; main.style.viewTransitionName = 'page'; $('.hbar').style.viewTransitionName = 'bar'
  const t = document.startViewTransition(async () => { show(); await new Promise(r => setTimeout(r)); root.style.setProperty('--dy', top - main.getBoundingClientRect().top + 'px') }); slide = t
  const end = () => { if (slide !== t) return; sliding = false; delete root.dataset.way; main.style.viewTransitionName = $('.hbar').style.viewTransitionName = '' }; t.ready.catch(() => {}); t.finished.then(end, end)
}
let slide = null
Move.watch($('.tabs'), '[aria-current]'); Move.watch($('#sort'), '[aria-pressed=true]'); Move.watch($('#tags'), '.tag[aria-pressed=true]', true)
function show() {
  const h = location.hash.slice(1)
  if (h.startsWith('look=')) { const id = h.slice(5); if (!/^([a-z][a-z\d-]{2,40}|[1-9]\d{0,8})$/.test(id)) return leave(); $('#make').hidden = true; $('#feed').hidden = false; if (!$('#grid').children.length) load(); return showLook(id) }
  shut(); if (!h && location.href.endsWith('#')) history.replaceState(null, '', location.pathname + location.search)
  const mk = h === 'new' || h.startsWith('new='); $('#make').hidden = !mk; $('#feed').hidden = mk
  if (mk) { if (h.length > 4) { $('#fCode').value = h.slice(4); history.replaceState(null, '', '#new'); codeHint() } formMode(); return marks('') }
  const t = h === 'liked' || h === 'mine' ? h : 'all', same = t === tab && shown && !h && all; tab = t; head(...{ all: ['hAll', 'pAll'], liked: ['hLiked', 'pLiked'], mine: ['hMine', 'pMine'] }[t]); $('#tools').hidden = t !== 'all'; marks(t); if (!same) load()
}
const head = (a, b) => { $('#title').textContent = T(a); $('#lead').textContent = T(b) }
const marks = t => { for (const a of $$('[data-tab]')) a.dataset.tab === t ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current') }
function words() {
  document.documentElement.lang = lang; for (const e of $$('[data-i]')) e.textContent = T(e.dataset.i); for (const e of $$('[data-ia]')) e.setAttribute('aria-label', T(e.dataset.ia)); for (const e of $$('[data-ip]')) e.placeholder = T(e.dataset.ip)
  $('#lang').textContent = lang === 'uk' ? 'English' : 'Українська'; $('#lang').lang = lang === 'uk' ? 'en' : 'uk'; paintMe(); wallHint(); codeHint(); formMode()
}
const sorts = () => { for (const b of $$('[data-sort]')) b.setAttribute('aria-pressed', b.dataset.sort === sort) }
for (const b of $$('[data-sort]')) b.onclick = () => { sort = b.dataset.sort; sorts(); load() }
let ft; $('#find').oninput = e => { clearTimeout(ft); ft = setTimeout(() => { find = e.target.value; load() }, 250) }
$('#more').onclick = () => flow(more); $('#login').onclick = signIn; $('#logout').onclick = () => { Move.flip($('#logout').parentNode, () => leaveMe(true), { ghosts: false }); load() }
$('#lang').onclick = () => Move.soft(async () => { lang = lang === 'uk' ? 'en' : 'uk'; mem.set('lang', lang); cards = new WeakMap(); words(); shown = 0; if (location.hash.startsWith('#look=')) load(); route(); await new Promise(r => setTimeout(r)) })
addEventListener('hashchange', route)
;(async () => {
  words(); sorts(); head('hAll', 'pAll')
  try { const c = await (await fetch('config.json')).json(); if (/^[\w.-]+\/[\w.-]+$/.test(c.repo)) repo = c.repo; if (/^https?:\/\/[\w.:-]+$/.test(c.login)) login = c.login } catch {}
  draft.load(); await arrive(); paintMe(); route()
})()
