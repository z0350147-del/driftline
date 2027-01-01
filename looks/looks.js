'use strict'
// Спільнота: стрічка, вподобане, своє й публікація. Текст від людей іде лише через textContent
const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)]
const mem = { get(k) { try { return localStorage.getItem('dl-' + k) } catch { return null } }, set(k, v) { try { v === null ? localStorage.removeItem('dl-' + k) : localStorage.setItem('dl-' + k, v) } catch {} } }
let lang = mem.get('lang') === 'uk' ? 'uk' : 'en'
const T = (k, o = {}) => WORDS[k][lang === 'uk' ? 1 : 0].replace(/\{(\w+)\}/g, (_, n) => o[n])
const ICON = { heart: 'M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7a4.3 4.3 0 0 1 7.5 2.8C19.5 15.4 12 20 12 20Z', down: 'M12 4v11m-4.5-4.5L12 15l4.5-4.5M5 20h14' }
const svg = n => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'), p = document.createElementNS(s.namespaceURI, 'path'); s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('aria-hidden', 'true'); p.setAttribute('d', ICON[n]); s.append(p); return s }
const el = (t, c, x) => { const e = document.createElement(t); if (c) e.className = c; if (x !== undefined) e.textContent = x; return e }
let tt; const toast = k => { const t = $('#toast'); t.textContent = T(k); try { t.hidePopover(); t.showPopover() } catch {} clearTimeout(tt); tt = setTimeout(() => { try { t.hidePopover() } catch {} }, 2600) }
const num = n => new Intl.NumberFormat(lang === 'uk' ? 'uk-UA' : 'en-GB', { notation: n > 9999 ? 'compact' : 'standard' }).format(n)

// ── база ──
let C = null, ses = null, me = null, boss = false, hearts = new Set()
try { ses = JSON.parse(mem.get('hub')) } catch {}
const rnd = () => btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(48)))).replace(/\+/g, '-').replace(/\//g, '_')
const keep = s => { ses = s && { a: s.access_token, r: s.refresh_token, t: Date.now() + s.expires_in * 1000, id: s.user.id }; mem.set('hub', ses && JSON.stringify(ses)) }
const auth = (grant, body) => fetch(C.url + '/auth/v1/token?grant_type=' + grant, { method: 'POST', headers: { apikey: C.key, 'content-type': 'application/json' }, body: JSON.stringify(body) })
async function token() {
  if (!ses) return ''
  if (ses.t - Date.now() > 60000) return ses.a
  const renew = async () => {
    try { const s = JSON.parse(mem.get('hub')); if (s && s.t - Date.now() > 60000) { ses = s; return s.a } } catch {}   // інша вкладка вже оновила
    const r = await auth('refresh_token', { refresh_token: ses.r })
    if (r.ok) keep(await r.json()); else if (r.status < 500 && r.status !== 429) { keep(null); me = null; boss = false; hearts.clear(); paintMe() }
    return ses?.a ?? ''
  }
  return navigator.locks ? navigator.locks.request('dl-hub', renew) : renew()
}
async function api(path, { method = 'GET', body, type = 'application/json', prefer } = {}) {
  const t = await token(), h = { apikey: C.key }
  if (t) h.authorization = 'Bearer ' + t
  if (body !== undefined) h['content-type'] = type
  if (prefer) h.prefer = prefer
  const r = await fetch(C.url + path, { method, headers: h, body: body === undefined || body instanceof Blob ? body : JSON.stringify(body) })
  const x = await r.text(); let j = null; try { j = x ? JSON.parse(x) : null } catch {}
  if (!r.ok) throw Object.assign(new Error(j?.message || r.status), { status: r.status, code: j?.code })
  return j
}
const rest = (t, q) => api('/rest/v1/' + t + '?' + new URLSearchParams(q))
const file = (b, p) => C.url + '/storage/v1/object/public/' + b + '/' + p
const COLS = 'id,title,about,shot,wall,wall_name,likes,gets,hidden,owner,by:people!looks_owner_fkey(login,pic)'

async function login(back = location.hash) {
  const v = rnd(), d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(v))
  sessionStorage.setItem('dl-pkce', v); sessionStorage.setItem('dl-back', back)
  const q = new URLSearchParams({ provider: 'github', redirect_to: location.origin + location.pathname, code_challenge: btoa(String.fromCharCode(...new Uint8Array(d))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, ''), code_challenge_method: 's256' })
  location.href = C.url + '/auth/v1/authorize?' + q
}
async function returned() {
  const q = new URLSearchParams(location.search); if (!q.has('code') && !q.has('error')) return
  const v = sessionStorage.getItem('dl-pkce'), back = sessionStorage.getItem('dl-back') || ''
  sessionStorage.removeItem('dl-pkce'); sessionStorage.removeItem('dl-back'); history.replaceState(null, '', location.pathname + back)
  const r = q.has('code') && v ? await auth('pkce', { auth_code: q.get('code'), code_verifier: v }).catch(() => null) : null
  if (r?.ok) keep(await r.json()); else toast('eLogin')
}
async function whoami() {
  if (!await token()) return
  const [p, l, b] = await Promise.all([rest('people', { id: 'eq.' + ses.id, select: 'login,pic' }), rest('likes', { select: 'look', limit: 1000 }), api('/rest/v1/rpc/am_i_boss', { method: 'POST', body: {} })])
  me = p[0] ? { id: ses.id, ...p[0] } : null; hearts = new Set(l.map(x => x.look)); boss = b === true
}
function logout() { token().then(t => fetch(C.url + '/auth/v1/logout?scope=local', { method: 'POST', headers: { apikey: C.key, authorization: 'Bearer ' + t } })).catch(() => {}).finally(() => { keep(null); me = null; boss = false; hearts.clear(); paintMe(); route() }) }
function paintMe() { $('#login').hidden = !!me; $('#me').hidden = !me; if (me) { $('#me img').src = me.pic || '../favicon.svg'; $('#me span').textContent = T('logout'); $('#me').title = me.login; $('#me').setAttribute('aria-label', T('logout') + ', ' + me.login) } }

// ── стрічка ──
let tab = 'all', sort = 'new', find = '', rows = [], turn = 0
const PAGE = 24
function numbers(box, l, where) {
  const h = where || el('button', 'heart'), g = el('span', 'gets'); h.type = 'button'; h.replaceChildren(svg('heart'), el('span', '', num(l.likes))); h.setAttribute('aria-pressed', hearts.has(l.id)); h.setAttribute('aria-label', T('likes') + ': ' + l.likes); h.onclick = () => heart(l)
  g.append(svg('down'), el('span', '', num(l.gets)), el('span', 'vh', T('gets'))); g.title = T('gets'); if (box) box.append(h, g); return g
}
function card(l) {
  const c = el('article', 'card'), b = el('button', 'pic'), i = el('img'), n = el('div', 'nums')
  c.dataset.id = l.id; i.loading = 'lazy'; i.alt = l.title; i.src = file('shots', l.shot); b.append(i); b.onclick = () => { location.hash = 'look=' + l.id }
  numbers(n, l); c.append(b, el('h3', '', l.title), el('p', 'by', l.by?.login ?? ''), n); if (l.hidden) c.append(el('span', 'flag', T('hid'))); return c
}
function note(k, b, act) { const n = $('#note'); n.hidden = !k; if (!k) return; n.firstElementChild.textContent = T(k); n.lastElementChild.hidden = !b; if (b) { n.lastElementChild.textContent = T(b); n.lastElementChild.onclick = act } }
async function load(more) {
  const my = ++turn, grid = $('#grid'); if (!more) { rows = []; grid.replaceChildren(...Array.from({ length: 6 }, () => el('div', 'card sk'))) }
  note(); $('#more').hidden = true
  if (!C?.url) { grid.replaceChildren(); return note('soon') }
  if (tab !== 'all' && !me) { grid.replaceChildren(); return note('needLogin', 'login', () => login()) }
  const q = { select: COLS, limit: PAGE, offset: rows.length, order: { new: 'created_at.desc', likes: 'likes.desc,created_at.desc', gets: 'gets.desc,created_at.desc' }[tab === 'all' ? sort : 'new'] + ',id' }
  if (tab === 'mine') q.owner = 'eq.' + me.id
  const f = find.replace(/[*%\\,()"]/g, ' ').trim(); if (f && tab === 'all') q.title = 'ilike.*' + f + '*'
  try {
    const got = tab === 'liked' ? (await rest('likes', { select: `look(${COLS})`, order: 'at.desc', limit: PAGE, offset: rows.length })).map(x => x.look) : await rest('looks', q)
    if (my !== turn) return
    if (!more) grid.replaceChildren()
    const seen = new Set(rows.map(r => r?.id)), add = got.filter(l => l && !seen.has(l.id)); rows.push(...got); grid.append(...add.map(card))
    $('#more').hidden = got.length < PAGE
    if (!grid.children.length) note(tab === 'liked' ? 'emptyLiked' : tab === 'mine' ? 'emptyMine' : f ? 'emptyFind' : 'empty', tab === 'mine' ? 'publish' : '', () => { location.hash = 'new' })
    if (tab === 'mine' && boss) { const b = el('button', 'btn small', T('starter')); b.onclick = () => starters(b); grid.append(b) }
  } catch (e) { if (my !== turn) return; if (!more) grid.replaceChildren(); note('down', 'again', () => load(more)) }
}
const wait = new Set()
async function heart(l) {
  if (!me) return login(); if (wait.has(l.id)) return
  const on = !hearts.has(l.id), set = y => { if (y === hearts.has(l.id)) return; y ? hearts.add(l.id) : hearts.delete(l.id); const n = Math.max(0, l.likes + (y ? 1 : -1)); for (const x of [...rows, now]) if (x?.id === l.id) x.likes = n; l.likes = n; paint(l) }
  wait.add(l.id); set(on)
  try { on ? await api('/rest/v1/likes', { method: 'POST', body: { look: l.id } }) : await api('/rest/v1/likes?look=eq.' + l.id + '&person=eq.' + me.id, { method: 'DELETE' }) }
  catch (e) { if (e.code !== '23505') { set(!on); toast('down') } }
  wait.delete(l.id)
}
function paint(l) { for (const c of $$('.card')) if (c.dataset.id === l.id) { const n = c.querySelector('.nums'); n.replaceChildren(); numbers(n, l) } if (now?.id === l.id) nums() }

// ── один присет ──
let now = null, sure = 0
const nums = () => { const g = numbers(null, now, $('#lHeart')); $('#lGets').replaceChildren(...g.childNodes) }
const fname = n => 'Driftline_' + (n.normalize('NFC').replace(/[^\p{L}\p{N}]+/gu, '_').replace(/^_+|_+$/g, '').slice(0, 40) || 'wallpaper') + '.jpg'
async function open(id) {
  let l = rows.find(x => x?.id === id)
  try { l = l && { ...l } ; if (!l) l = (await rest('looks', { id: 'eq.' + id, select: COLS }))[0] } catch { toast('down'); return leave() }
  if (!l) { toast('gone'); return leave() }
  if (location.hash !== '#look=' + id) return
  now = l; sure = 0; $('#lShot').src = file('shots', l.shot); $('#lShot').alt = l.title; $('#lTitle').textContent = l.title; $('#lAbout').textContent = l.about; $('#lHint').textContent = ''
  const a = $('#look .by a'); a.textContent = l.by?.login ?? ''; a.href = 'https://github.com/' + encodeURIComponent(l.by?.login ?? ''); $('#look .by img').src = l.by?.pic || '../favicon.svg'
  $('#lWall').hidden = !l.wall; $('#lWall').title = l.wall ? fname(l.wall_name) : ''; $('#lDrop').hidden = !(me && (l.owner === me.id || boss)); $('#lDrop').textContent = T('drop'); $('#lReport').hidden = me?.id === l.owner; $('#lShow').hidden = !(boss && l.hidden); nums()
  if (!$('#look').open) $('#look').showModal()
}
const leave = () => { location.hash = { all: '', liked: 'liked', mine: 'mine' }[tab] }
const took = async () => { const l = now; await api('/rest/v1/rpc/take_look', { method: 'POST', body: { l: l.id } }).catch(() => {}); const r = await rest('looks', { id: 'eq.' + l.id, select: 'gets' }).catch(() => []); if (r[0]) { for (const x of [...rows, l]) if (x?.id === l.id) x.gets = r[0].gets; paint(l) } }
async function copy(t) { try { await navigator.clipboard.writeText(t); toast('copied') } catch { const a = el('textarea'); a.value = t; $('#look').append(a); a.select(); document.execCommand('copy'); a.remove(); toast('copied') } }
$('#lUse').onclick = () => { $('#lHint').textContent = T('useHint'); location.href = 'driftline://look/' + now.id }
$('#lCode').onclick = async () => { try { const r = await rest('looks', { id: 'eq.' + now.id, select: 'code' }); await copy(r[0].code); took() } catch { toast('down') } }
$('#lWall').onclick = async e => { const b = e.currentTarget, l = now; b.disabled = true; try { const r = await fetch(file('walls', l.wall)); if (!r.ok) throw 0; const a = el('a'), u = URL.createObjectURL(await r.blob()); a.href = u; a.download = fname(l.wall_name); document.body.append(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(u), 60000); took() } catch { toast('down') } b.disabled = false }
$('#lShare').onclick = () => copy(location.origin + location.pathname + '#look=' + now.id)
$('#lReport').onclick = async () => { if (!me) return login(); try { await api('/rest/v1/reports', { method: 'POST', body: { look: now.id } }) } catch (e) { if (e.code !== '23505') return toast('down') } toast('reported') }
$('#lShow').onclick = async () => { try { await api('/rest/v1/rpc/show_look', { method: 'POST', body: { l: now.id, yes: true } }); $('#look').close(); load() } catch { toast('down') } }
$('#lDrop').onclick = async e => {
  if (!sure) { sure = 1; e.currentTarget.textContent = T('dropSure'); return }
  const l = now; try { const r = await api('/rest/v1/looks?id=eq.' + l.id, { method: 'DELETE', prefer: 'return=representation' }); if (!r?.length) throw 0 } catch { return toast('down') }
  for (const [b, p] of [['shots', l.shot], ['walls', l.wall]]) if (p) api('/storage/v1/object/' + b, { method: 'DELETE', body: { prefixes: [p] } }).catch(() => {})
  rows = rows.filter(x => x?.id !== l.id); for (const c of $$('.card')) if (c.dataset.id === l.id) c.remove(); $('#look').close(); toast('dropped')
}
$('#lClose').onclick = () => $('#look').close()
$('#look').onclick = e => { if (e.target === e.currentTarget) e.currentTarget.close() }
$('#look').onclose = () => { now = null; if (location.hash.startsWith('#look=')) leave() }

// ── публікація ──
const pics = { shot: null, wall: null }
async function shrink(f, w, h, q, most, mark) {
  const b = await createImageBitmap(f, { imageOrientation: 'from-image' }), k = Math.min(1, w / b.width, h / b.height), c = el('canvas'); c.width = Math.max(1, Math.round(b.width * k)); c.height = Math.max(1, Math.round(b.height * k))
  const x = c.getContext('2d'); x.fillStyle = '#000'; x.fillRect(0, 0, c.width, c.height); x.imageSmoothingQuality = 'high'; x.drawImage(b, 0, 0, c.width, c.height); b.close()
  let o; do { o = await new Promise(r => c.toBlob(r, 'image/jpeg', q)); q -= 0.1 } while (o && o.size > most - 500 && q > 0.35)
  if (!o || o.size > most - 500) throw 0
  return o
}
// хто поділився, лежить у самому файлі: коментар одразу після початку JPEG
async function sign(b, text) { const t = new TextEncoder().encode(text), h = new Uint8Array(6 + t.length); h.set([255, 216, 255, 254, t.length + 2 >> 8, t.length + 2 & 255]); h.set(t, 6); return new Blob([h, b.slice(2)], { type: 'image/jpeg' }) }
async function pick(k, f) {
  if (!f) return; const box = $('#' + k + 'Box'), im = box.querySelector('img')
  try { pics[k] = await (k === 'shot' ? shrink(f, 1600, 1000, .86, 1e6) : shrink(f, 3840, 2400, .9, 5e6)) } catch { return bad('ePic') }
  URL.revokeObjectURL(im.src); im.src = URL.createObjectURL(pics[k]); im.hidden = false; box.classList.add('full'); bad()
  if (k === 'wall') { $('#wallMore').hidden = false; if (!$('#fWall').value) $('#fWall').value = (f.name || '').replace(/\.\w+$/, '').replace(/[<>/\\_-]+/g, ' ').trim().slice(0, 40); wallHint() }
}
function clearPic(k) { pics[k] = null; const b = $('#' + k + 'Box'); b.classList.remove('full'); b.querySelector('img').hidden = true; b.querySelector('input').value = ''; if (k === 'wall') { $('#wallMore').hidden = true; $('#fWall').value = ''; $('#fOk').checked = false } }
const wallHint = () => { $('#wallHint').textContent = T('savedAs', { n: fname($('#fWall').value) }) }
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
  if (!$('#fTitle').value && typeof r.o.name === 'string') $('#fTitle').value = r.o.name.replace(/[<>]/g, '').slice(0, 32)
}
async function publish({ title, about, code, shot, wall, wall_name }) {
  const put = async (b, f) => { const p = me.id + '/' + crypto.randomUUID() + '.jpg'; await api('/storage/v1/object/' + b + '/' + p, { method: 'POST', body: f, type: 'image/jpeg' }); up.push([b, p]); return p }, up = []
  try { const s = await put('shots', shot), w = wall ? await put('walls', await sign(wall, `Driftline, ${wall_name}, shared by ${me.login}`)) : null
    return (await api('/rest/v1/looks?select=id', { method: 'POST', prefer: 'return=representation', body: { title, about, code, shot: s, ...(w ? { wall: w, wall_name } : {}) } }))[0].id
  } catch (e) { for (const [b, p] of up) api('/storage/v1/object/' + b, { method: 'DELETE', body: { prefixes: [p] } }).catch(() => {}); throw e }
}
$('#form').onsubmit = async e => {
  e.preventDefault(); const v = k => $('#' + k).value.trim(), title = v('fTitle').replace(/\s+/g, ' '), about = v('fAbout'), wn = v('fWall').replace(/[\s/\\<>]+/g, ' ').trim(); bad()
  if (!me) return login('#new'); if (!pics.shot) return bad('eShot'); if (title.length < 2 || /[<>]/.test(title)) return bad('eTitle'); if (/[<>]/.test(about)) return bad('eAbout')
  const r = await decode(v('fCode')); if (!r) return bad('eCode'); if (pics.wall && !wn) return bad('eWall'); if (pics.wall && !$('#fOk').checked) return bad('eOk')
  const b = $('#send'); b.disabled = true; b.textContent = T('sending')
  try { const id = await publish({ title, about, code: r.code, shot: pics.shot, wall: pics.wall, wall_name: wn }); $('#form').reset(); clearPic('shot'); clearPic('wall'); $('#codeHint').textContent = ''; sort = 'new'; toast('done'); location.hash = 'mine'; await new Promise(r => setTimeout(r)); location.hash = 'look=' + id }
  catch (x) { bad(/day limit/.test(x.message) ? 'eDay' : x.code === '23505' ? 'eTwice' : x.status === 403 || /row-level/.test(x.message) ? 'eRoom' : 'eSend') }
  b.disabled = false; b.textContent = T('publish')
}
for (const k of ['shot', 'wall']) { const b = $('#' + k + 'Box'); $('#' + k).onchange = e => pick(k, e.target.files[0]); b.ondragover = e => { e.preventDefault(); b.classList.add('over') }; b.ondragleave = () => b.classList.remove('over'); b.ondrop = e => { e.preventDefault(); b.classList.remove('over'); pick(k, e.dataTransfer.files[0]) } }
addEventListener('paste', e => { if ($('#make').hidden) return; const f = [...(e.clipboardData?.files ?? [])].find(f => f.type.startsWith('image/')); if (f) { e.preventDefault(); pick(pics.shot && !pics.wall ? 'wall' : 'shot', f) } })
$('#fCode').oninput = codeHint; $('#fWall').oninput = wallHint; $('#noWall').onclick = () => clearPic('wall')
// перші присети від самого Driftline: бачить лише власник сайту
async function starters(b) {
  b.disabled = true; const l = await (await fetch('starter/list.json')).json()
  for (const x of l) { const g = async n => (await fetch('starter/' + n)).blob(); b.textContent = x.title; try { await publish({ ...x, shot: await g(x.shot), wall: await g(x.wall) }) } catch (e) { if (e.code !== '23505') { toast('eSend'); break } } } load()
}

// ── адреси й мова ──
function route() {
  const h = location.hash.slice(1)
  if (h.startsWith('look=')) { const id = h.slice(5); if (!/^[0-9a-f-]{36}$/.test(id)) return leave(); $('#make').hidden = true; $('#feed').hidden = false; if (!$('#grid').children.length) load(); return C?.url ? open(id) : undefined }
  if ($('#look').open) $('#look').close()
  const mk = h === 'new' || h.startsWith('new='); $('#make').hidden = !mk; $('#feed').hidden = mk
  if (mk) {
    if (!C?.url) { $('#make').hidden = true; $('#feed').hidden = false; $('#grid').replaceChildren(); return note('soon') }
    if (h.length > 4) { sessionStorage.setItem('dl-code', h.slice(4)); history.replaceState(null, '', '#new') }
    const c = sessionStorage.getItem('dl-code'); if (c && me) { $('#fCode').value = c; sessionStorage.removeItem('dl-code'); codeHint() }
    if (!me) { $('#make').hidden = true; $('#feed').hidden = false; $('#grid').replaceChildren(); turn++; $('#more').hidden = true; head('newH', 'newP'); $('#tools').hidden = true; return note('needLogin', 'login', () => login('#new')) }
    marks(''); return
  }
  const t = h === 'liked' || h === 'mine' ? h : 'all', same = t === tab && rows.length && !h; tab = t; head(...{ all: ['hAll', 'pAll'], liked: ['hLiked', 'pLiked'], mine: ['hMine', 'pMine'] }[t]); $('#tools').hidden = t !== 'all'; marks(t); if (!same) load()
}
const head = (a, b) => { $('#title').textContent = T(a); $('#lead').textContent = T(b) }
const marks = t => { for (const a of $$('[data-tab]')) a.dataset.tab === t ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current') }
function words() {
  document.documentElement.lang = lang; for (const e of $$('[data-i]')) e.textContent = T(e.dataset.i); for (const e of $$('[data-ia]')) e.setAttribute('aria-label', T(e.dataset.ia)); for (const e of $$('[data-ip]')) e.placeholder = T(e.dataset.ip)
  $('#lang').textContent = lang === 'uk' ? 'English' : 'Українська'; $('#lang').lang = lang === 'uk' ? 'en' : 'uk'; paintMe(); wallHint(); codeHint()
}
const sorts = () => { for (const b of $$('[data-sort]')) b.setAttribute('aria-pressed', b.dataset.sort === sort) }
for (const b of $$('[data-sort]')) b.onclick = () => { sort = b.dataset.sort; sorts(); load() }
let ft; $('#find').oninput = e => { clearTimeout(ft); ft = setTimeout(() => { find = e.target.value; load() }, 300) }
$('#more').onclick = () => load(true); $('#login').onclick = () => login(); $('#me').onclick = logout
$('#lang').onclick = () => { lang = lang === 'uk' ? 'en' : 'uk'; mem.set('lang', lang); words(); rows = []; route() }
addEventListener('hashchange', route)
;(async () => {
  words(); sorts()
  try { const c = await (await fetch('config.json', { cache: 'no-cache' })).json(); if (c.url && (/^https:\/\/[a-z0-9]+\.supabase\.co$/.test(c.url) || c.url === location.origin)) C = c; else C = {} } catch { C = {} }
  if (C.url) { await returned(); try { await whoami() } catch {} }
  paintMe(); head('hAll', 'pAll'); marks('all'); route()
})()
