'use strict'
// Спільнота без власного сервера: кожен присет це відкрита заявка з міткою look у репозиторії Driftline, лайк це 👍 під нею.
// Текст від людей іде лише через textContent, картинки лише з GitHub
const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)]
const mem = { get(k) { try { return localStorage.getItem('dl-' + k) } catch { return null } }, set(k, v) { try { v === null ? localStorage.removeItem('dl-' + k) : localStorage.setItem('dl-' + k, v) } catch {} } }
let lang = mem.get('lang') === 'uk' ? 'uk' : 'en'
const T = (k, o = {}) => WORDS[k][lang === 'uk' ? 1 : 0].replace(/\{(\w+)\}/g, (_, n) => o[n])
const svg = d => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'), p = document.createElementNS(s.namespaceURI, 'path'); s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('aria-hidden', 'true'); p.setAttribute('d', d); s.append(p); return s }
const HEART = 'M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7a4.3 4.3 0 0 1 7.5 2.8C19.5 15.4 12 20 12 20Z'
const el = (t, c, x) => { const e = document.createElement(t); if (c) e.className = c; if (x !== undefined) e.textContent = x; return e }
let tt; const toast = k => { const t = $('#toast'); t.textContent = T(k); try { t.hidePopover() } catch {} try { t.showPopover() } catch {} clearTimeout(tt); tt = setTimeout(() => { try { t.hidePopover() } catch {} }, 2600) }
const num = n => new Intl.NumberFormat(lang === 'uk' ? 'uk-UA' : 'en-GB', { notation: n > 9999 ? 'compact' : 'standard' }).format(n)
const say = (t, n) => String(t ?? '').replace(/[<>\x00-\x1f\u200b-\u200f\u2028-\u202e\u2066-\u2069]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, n)
const LOGIN = /^[a-z\d](?:-?[a-z\d]){0,38}$/i

// ── звідки беремо ──
let repo = 'z0350147-del/driftline', all = null, me = mem.get('me') || ''
if (!LOGIN.test(me)) me = ''
const hub = () => 'https://github.com/' + repo
// поля форми: «### Назва», під нею відповідь; перший такий заголовок і є справжній
function parts(body) { const o = {}, l = body.replace(/\r/g, '').split(/^### (.+?)[ \t]*$/m); for (let i = 1; i < l.length; i += 2) { const k = l[i].trim(); if (!(k in o)) o[k] = l[i + 1].trim() === '_No response_' ? '' : l[i + 1].trim() } return o }
const pic = t => /https:\/\/github\.com\/user-attachments\/assets\/[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}/.exec(t || '')?.[0] ?? ''
async function read(i) {
  const p = parts(i.body || ''), r = await decode(p['Look code'] || ''), shot = pic(p['Screenshot of the desktop']); if (!r || !shot) return null
  return { id: String(i.number), title: say(i.title, 32) || 'Driftline', about: (p.Description || '').replace(/!?\[[^\]]*\]\([^)]*\)|<[^>]*>/g, '').trim().slice(0, 300), code: r.code, shot, wall: pic(p.Wallpaper), name: say(p['Wallpaper name'], 40) || say(i.title, 40), likes: i.likes, fans: i.fans, by: i.user.login, at: Date.parse(i.created_at) }
}
// наживо з GitHub (60 запитів за годину на людину), тому пам'ятаємо пару хвилин. Хто саме лайкнув, знає список, який репозиторій складає сам
async function live() {
  try { const s = JSON.parse(sessionStorage.getItem('dl-looks')); if (Date.now() - s.t < 120000) return s.l } catch {}
  const out = []
  for (let p = 1; p < 11; p++) {
    const r = await fetch(`https://api.github.com/repos/${repo}/issues?state=open&labels=look&per_page=100&page=${p}`, { headers: { accept: 'application/vnd.github+json' }, signal: AbortSignal.timeout(12000) })
    if (!r.ok) throw Object.assign(new Error(), { busy: r.status === 403 || r.status === 429 })
    const l = await r.json(); out.push(...l.filter(i => !i.pull_request).map(i => ({ number: i.number, title: i.title, body: i.body, created_at: i.created_at, user: { login: i.user.login }, likes: i.reactions['+1'] }))); if (l.length < 100) break
  }
  try { sessionStorage.setItem('dl-looks', JSON.stringify({ t: Date.now(), l: out })) } catch {}
  return out
}
const saved = () => fetch(`https://raw.githubusercontent.com/${repo}/looks-data/looks.json`, { signal: AbortSignal.timeout(4000) }).then(r => r.ok ? r.json() : [])
async function fetchAll() {
  const [a, b, c] = await Promise.allSettled([live(), saved(), fetch('starter/list.json').then(r => r.json())])
  const fans = new Map((b.value ?? []).map(i => [i.number, i.fans])), raw = a.value ?? b.value ?? []
  const people = (await Promise.all(raw.map(i => read({ ...i, fans: fans.get(i.number) ?? [] }).catch(() => null)))).filter(Boolean)
  const ours = (c.value ?? []).map(x => ({ id: x.wall.replace('-wall.jpg', ''), title: x.title, about: x.about, code: x.code, shot: 'starter/' + x.shot, wall: 'starter/' + x.wall, name: x.wall_name, likes: 0, fans: [], by: '', at: 0 }))
  if (a.status === 'rejected' && b.status === 'rejected' && !ours.length) throw a.reason
  return { list: [...people, ...ours], short: a.status === 'rejected' && !(b.value ?? []).length ? a.reason.busy ? 'busy' : 'down' : '' }
}

// ── стрічка ──
let tab = 'all', sort = 'new', find = '', shown = 0, short = ''
const PAGE = 24
const same_ = (a, b) => a.toLowerCase() === b.toLowerCase(), mine = l => me && same_(l.by, me), liked = l => me && l.fans.some(f => same_(f, me))
function heart(l, h = el('button', 'heart')) {
  h.type = 'button'; h.replaceChildren(svg(HEART), el('span', '', num(l.likes))); h.setAttribute('aria-pressed', !!liked(l)); h.setAttribute('aria-label', T('likes') + ': ' + l.likes); h.title = T('likeHint'); h.hidden = !l.by
  h.onclick = () => { toast('likeHint'); window.open(`${hub()}/issues/${l.id}`, '_blank', 'noopener') }; return h
}
function card(l) {
  const c = el('article', 'card'), b = el('button', 'pic'), i = el('img'), n = el('div', 'nums')
  i.loading = 'lazy'; i.alt = l.title; i.src = l.shot; i.onerror = () => { i.onerror = null; i.src = '../favicon.svg' }; b.append(i); b.onclick = () => { location.hash = 'look=' + l.id }
  if (l.by) n.append(heart(l)); c.append(b, el('h3', '', l.title), el('p', 'by', l.by || T('ours')), n); return c
}
function note(k, b, act) { const n = $('#note'); n.hidden = !k; if (!k) return; n.firstElementChild.textContent = T(k); n.lastElementChild.hidden = !b; if (b) { n.lastElementChild.textContent = T(b); n.lastElementChild.onclick = act } }
let getting = null
const ready = () => all ? Promise.resolve() : getting ??= fetchAll().then(r => { all = r.list; short = r.short }).finally(() => { getting = null })
async function load() {
  const grid = $('#grid'), t = tab; note(); $('#more').hidden = true; shown = 0
  if (tab !== 'all' && !me) { grid.replaceChildren(); return note('needLogin', 'login', ask) }
  if (!all) grid.replaceChildren(...Array.from({ length: 6 }, () => el('div', 'card sk')))
  try { await ready() } catch (e) { grid.replaceChildren(); return note(e?.busy ? 'busy' : 'down', 'again', load) }
  if (t !== tab) return
  grid.replaceChildren(); note(); shown = 0; more()
}
function pickList() {
  const f = find.trim().toLowerCase(), by = sort === 'likes' ? (a, b) => b.likes - a.likes || b.at - a.at : (a, b) => b.at - a.at
  return all.filter(l => tab === 'mine' ? mine(l) : tab === 'liked' ? liked(l) : !f || l.title.toLowerCase().includes(f) || l.by.toLowerCase().includes(f)).sort(by)
}
function more() {
  const l = pickList(), part = l.slice(shown, shown + PAGE); $('#grid').append(...part.map(card)); shown += part.length; $('#more').hidden = shown >= l.length
  if (!l.length) note(tab === 'liked' ? 'emptyLiked' : tab === 'mine' ? 'emptyMine' : find ? 'emptyFind' : 'empty', tab === 'liked' ? '' : 'publish', () => { location.hash = 'new' })
  else if (short && tab === 'all') note(short, 'again', () => { all = null; load() })
}

// ── один присет ──
let now = null
const fname = n => 'Driftline_' + (n.normalize('NFC').replace(/[^\p{L}\p{N}]+/gu, '_').replace(/^_+|_+$/g, '').slice(0, 40) || 'wallpaper')
async function showLook(id) {
  try { await ready() } catch { toast('down'); return leave() }
  const l = all.find(x => x.id === id); if (!l) { toast('gone'); return leave() }
  if (location.hash !== '#look=' + id) return
  now = l; $('#lShot').src = l.shot; $('#lShot').alt = l.title; $('#lTitle').textContent = l.title; $('#lAbout').textContent = l.about; $('#lHint').textContent = ''
  const a = $('#look .by a'); a.textContent = l.by || T('ours'); a.href = l.by ? 'https://github.com/' + encodeURIComponent(l.by) : '../'; $('#look .by img').src = l.by ? `https://github.com/${encodeURIComponent(l.by)}.png?size=48` : '../favicon.svg'
  const w = $('#lWall'); w.hidden = !l.wall; if (l.wall) { w.href = l.wall; w.title = fname(l.name); w.download = l.by ? '' : fname(l.name) + '.jpg' }
  $('#lReport').hidden = !l.by; $('#lReport').href = `${hub()}/issues/${l.id}`; heart(l, $('#lHeart'))
  if (!$('#look').open) $('#look').showModal()
}
const leave = () => { location.hash = { all: '', liked: 'liked', mine: 'mine' }[tab] }
async function copy(t, k = 'copied', box = $('#look')) { try { await navigator.clipboard.writeText(t) } catch { const a = el('textarea'); a.value = t; box.append(a); a.select(); document.execCommand('copy'); a.remove() } toast(k) }
$('#lUse').onclick = () => { $('#lHint').textContent = T('useHint'); location.href = 'driftline://look/' + now.id }
$('#lCode').onclick = () => copy(now.code)
$('#lShare').onclick = () => copy(location.origin + location.pathname + '#look=' + now.id)
$('#lClose').onclick = () => $('#look').close()
for (const d of ['#look', '#ask']) $(d).onclick = e => { if (e.target === e.currentTarget) e.currentTarget.close() }
$('#look').onclose = () => { now = null; if (location.hash.startsWith('#look=')) leave() }

// ── моє ім'я: лише в цьому браузері ──
function ask() { $('#aBad').textContent = ''; $('#aName').value = me; $('#ask').showModal() }
$('#aClose').onclick = () => $('#ask').close()
$('#askForm').onsubmit = e => {
  e.preventDefault(); const n = $('#aName').value.trim().replace(/^@|^https?:\/\/github\.com\//, '')
  if (!LOGIN.test(n)) { $('#aBad').textContent = T('eName'); return }
  me = n; mem.set('me', n); $('#ask').close(); paintMe(); load()
}
function paintMe() { $('#login').hidden = !!me; $('#me').hidden = !me; if (me) { $('#me img').src = `https://github.com/${me}.png?size=72`; $('#me span').textContent = me; $('#me').title = T('logout'); $('#me').setAttribute('aria-label', T('logout') + ', ' + me) } }

// ── публікація: перевіряємо тут, а входить і підтверджує людина на GitHub ──
const wallHint = () => { const v = $('#fWall').value.trim(); $('#wallHint').textContent = v ? T('savedAs', { n: fname(v) }) : '' }
const bad = k => { $('#formBad').textContent = k ? T(k) : '' }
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
$('#form').onsubmit = async e => {
  e.preventDefault(); const v = k => $('#' + k).value.trim(), title = v('fTitle').replace(/\s+/g, ' '), about = v('fAbout'), wn = v('fWall').replace(/[\s/\\<>]+/g, ' ').trim(); bad()
  if (title.length < 2 || /[<>]/.test(title)) return bad('eTitle'); if (/[<>]/.test(about)) return bad('eAbout'); if (!v('fCode')) return bad('eCode')
  // вікно відкриваємо одразу: після очікування браузер його заблокував би
  const w = window.open('about:blank', '_blank'), r = await decode(v('fCode')); if (!r) { w?.close(); return bad('codeBad') }
  const q = new URLSearchParams({ template: 'look.yml', title }); if (about) q.set('about', about); if (wn) q.set('wall_name', wn)
  // дуже довгих адрес GitHub не приймає
  if ((q + r.code).length > 7000) await copy(r.code, 'goLong', document.body); else q.set('code', r.code)
  const u = `${hub()}/issues/new?${q}`; try { sessionStorage.removeItem('dl-looks') } catch {} all = null
  if (w) { w.opener = null; w.location.replace(u) } else location.href = u
}
$('#fCode').oninput = codeHint; $('#fWall').oninput = wallHint

// ── адреси й мова ──
function route() {
  const h = location.hash.slice(1)
  if (h.startsWith('look=')) { const id = h.slice(5); if (!/^([a-z][a-z\d-]{2,40}|[1-9]\d{0,8})$/.test(id)) return leave(); $('#make').hidden = true; $('#feed').hidden = false; if (!$('#grid').children.length) load(); return showLook(id) }
  if ($('#look').open) $('#look').close()
  const mk = h === 'new' || h.startsWith('new='); $('#make').hidden = !mk; $('#feed').hidden = mk
  if (mk) { if (h.length > 4) { $('#fCode').value = h.slice(4); history.replaceState(null, '', '#new'); codeHint() } return marks('') }
  const t = h === 'liked' || h === 'mine' ? h : 'all', same = t === tab && shown && !h && all; tab = t; head(...{ all: ['hAll', 'pAll'], liked: ['hLiked', 'pLiked'], mine: ['hMine', 'pMine'] }[t]); $('#tools').hidden = t !== 'all'; marks(t); if (!same) load()
}
const head = (a, b) => { $('#title').textContent = T(a); $('#lead').textContent = T(b) }
const marks = t => { for (const a of $$('[data-tab]')) a.dataset.tab === t ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current') }
function words() {
  document.documentElement.lang = lang; for (const e of $$('[data-i]')) e.textContent = T(e.dataset.i); for (const e of $$('[data-ia]')) e.setAttribute('aria-label', T(e.dataset.ia)); for (const e of $$('[data-ip]')) e.placeholder = T(e.dataset.ip)
  $('#lang').textContent = lang === 'uk' ? 'English' : 'Українська'; $('#lang').lang = lang === 'uk' ? 'en' : 'uk'; paintMe(); wallHint(); codeHint()
}
const sorts = () => { for (const b of $$('[data-sort]')) b.setAttribute('aria-pressed', b.dataset.sort === sort) }
for (const b of $$('[data-sort]')) b.onclick = () => { sort = b.dataset.sort; sorts(); load() }
let ft; $('#find').oninput = e => { clearTimeout(ft); ft = setTimeout(() => { find = e.target.value; load() }, 250) }
$('#more').onclick = more; $('#login').onclick = ask; $('#me').onclick = () => { me = ''; mem.set('me', null); paintMe(); if (tab !== 'all') load() }
$('#lang').onclick = () => { lang = lang === 'uk' ? 'en' : 'uk'; mem.set('lang', lang); words(); shown = 0; route() }
addEventListener('hashchange', route)
;(async () => {
  words(); sorts(); head('hAll', 'pAll')
  try { const c = await (await fetch('config.json')).json(); if (/^[\w.-]+\/[\w.-]+$/.test(c.repo)) repo = c.repo } catch {}
  route()
})()
