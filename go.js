// рух сайту в одному місці. Усе рухається лише у відповідь на людину й слухається вимикача «Анімації»
const Move = (() => {
  const root = document.documentElement, less = matchMedia('(prefers-reduced-motion:reduce)'), ease = 'cubic-bezier(.3,.05,.1,1)'
  const off = () => { let m = null; try { m = localStorage.getItem('dl-motion') } catch {} return m ? m !== 'on' : less.matches }
  root.classList.toggle('still', off())
  const tag = (n, c) => { const e = document.createElement(n); e.className = c; e.setAttribute('aria-hidden', 'true'); return e }

  /* ── поки йде перехід, браузер бачить лише його знімок, і клац губиться. Тож клац одразу завершує перехід і дістається кнопці ── */
  const HIT = 'a,button,summary,input,textarea,label'; let vt = null; const keep = t => { vt = t; const end = () => { if (vt === t) vt = null }; t.finished.then(end, end); return t }
  if (document.startViewTransition) { const start = document.startViewTransition.bind(document); document.startViewTransition = a => keep(start(a)) }
  addEventListener('click', e => {
    if (!vt || !e.isTrusted || e.target.closest?.(HIT)) return; vt.skipTransition(); const { clientX: x, clientY: y } = e, t = vt
    t.finished.catch(() => {}).then(() => { const n = document.elementFromPoint(x, y)?.closest(HIT); if (!n) return; if (n.matches('input,textarea')) n.focus(); else n.click() })
  }, true)

  /* ── між сторінками: їдуть убік, як столи, а острів розтягується в панель ── */
  const side = u => /\/looks\/(index\.html)?$/.test(new URL(u).pathname) ? 1 : 0
  const go = (e, from, to) => { const v = e.viewTransition; if (!v) return; v.ready?.catch(() => {}); if (off() || side(from) === side(to)) return v.skipTransition(); root.classList.add('came'); keep(v); v.types.add('page').add(side(to) ? 'next' : 'prev') }
  addEventListener('pageswap', e => { if (e.activation) go(e, e.activation.from?.url ?? location.href, e.activation.entry.url) })
  addEventListener('pagereveal', e => { const a = window.navigation?.activation, here = location.href; go(e, a?.from?.url ?? new URL(side(here) ? '../' : 'looks/', here).href, here) })

  /* ── м'яка зміна всього видимого: мова ── */
  function soft(fn) { if (off() || !document.startViewTransition) return fn(); let t; try { t = document.startViewTransition({ update: fn, types: ['soft'] }) } catch { return fn() } t.ready.catch(() => {}) }

  /* ── пігулка під вибраним перетікає на нове місце ── */
  function pill(box, sel, rows, old) {
    const on = box.querySelector(sel), known = old || box.classList.contains('has-pill'); let p = box.querySelector(':scope>.pill')
    if (!p) { p = tag('i', 'pill'); p.hidden = true; box.append(p); box.classList.add('has-pill'); if (rows) box.classList.add('rows') }
    if (rows) for (const b of box.children) if (b !== p) for (const n of [...b.childNodes]) if (n.nodeType === 3 && n.data.trim()) { const s = document.createElement('span'); n.replaceWith(s); s.append(n) }
    const was = old ?? (!p.hidden && p.offsetWidth && !p.dataset.out ? [p.offsetLeft, p.offsetWidth, p.offsetTop] : null); p.getAnimations().forEach(a => a.cancel()); delete p.dataset.out
    if (!on || !on.offsetWidth) { if (was && !off() && box.offsetWidth) { p.dataset.out = 1; p.animate([{}, { opacity: 0, transform: 'scale(.7)' }], 160).finished.then(() => { if (p.dataset.out) { p.hidden = true; delete p.dataset.out } }, () => {}) } else p.hidden = true; return }
    const to = [on.offsetLeft, on.offsetWidth, on.offsetTop]; p.hidden = false; p.style.left = to[0] + 'px'; p.style.width = to[1] + 'px'; p.style.top = to[2] + 'px'; p.style.height = on.offsetHeight + 'px'
    if (!known || off()) return; if (!was) { p.animate([{ opacity: 0, transform: 'scale(.7)' }, {}], { duration: 220, easing: 'cubic-bezier(.2,.5,.2,1)' }); return }
    if (Math.abs(was[0] - to[0]) < 1 && Math.abs(was[1] - to[1]) < 1 && Math.abs(was[2] - to[2]) < 1) return
    const px = (a, b) => ({ left: a + 'px', width: b + 'px' }), gap = to[0] + to[1] / 2 - was[0] - was[1] / 2, wide = Math.max(was[1], to[1]) + Math.min(36, Math.abs(gap) * .35)
    const c = getComputedStyle(box).color; on.animate([{ color: c }, { color: c, offset: .4 }, {}], 280)
    // на інший рядок їде навпростець, у своєму тягнеться
    if (Math.abs(was[2] - to[2]) > 1) p.animate([{ ...px(...was), top: was[2] + 'px' }, { ...px(...to), top: to[2] + 'px' }], { duration: 380, easing: ease })
    else p.animate([{ ...px(...was), easing: 'cubic-bezier(.4,0,.6,.6)' }, { ...px(was[0] + was[1] / 2 + gap * .5 - wide / 2, wide), offset: .32, easing: 'cubic-bezier(.2,.6,.2,1)' }, px(...to)], 380)
  }
  // сама стежить за кнопками, тож решті коду досить міняти aria-*
  function watch(box, sel, rows) {
    const run = () => pill(box, sel, rows), still = () => { const p = box.querySelector(':scope>.pill'), b = box.querySelector(sel); if (!p || p.hidden || p.dataset.out || !b) return run(); const go = p.getAnimations()[0]; if (go) { go.finished.then(still, () => {}); return } p.style.left = b.offsetLeft + 'px'; p.style.width = b.offsetWidth + 'px'; p.style.top = b.offsetTop + 'px'; p.style.height = b.offsetHeight + 'px' }
    new MutationObserver(l => { if (l.some(m => m.type === 'attributes' ? !m.target.matches('.pill') : m.target === box && [...m.addedNodes].some(n => !n.matches?.('.pill')))) run() }).observe(box, { subtree: true, childList: true, attributes: true, attributeFilter: ['aria-pressed', 'aria-selected', 'aria-current'] })
    // шрифт чи лічильник міняє ширину самих кнопок, а не рядка, тому стежимо й за ними
    const size = new ResizeObserver(still), all = () => { size.observe(box); for (const c of box.children) if (!c.matches('.pill')) size.observe(c) }
    new MutationObserver(all).observe(box, { childList: true }); all(); run()
  }

  /* ── список змінився: те, що лишилось, переїжджає, нове проступає, зайве тане ── */
  function flip(box, fn, { ghosts = false, real = () => true } = {}) {
    if (off()) return fn()
    const seen = r => r.bottom > -300 && r.top < innerHeight + 300 && r.right > -300 && r.left < innerWidth + 300, was = new Map(); for (const c of box.children) if (real(c) && c.offsetWidth) was.set(c, c.getBoundingClientRect()); fn(); let i = 0
    for (const c of box.children) {
      if (!real(c) || !c.offsetWidth) continue; for (const a of c.getAnimations()) if (!(a instanceof CSSTransition)) a.cancel()
      const o = was.get(c), n = c.getBoundingClientRect(); was.delete(c); if (!seen(n)) continue
      if (o) { const x = o.left - n.left, y = o.top - n.top; if (x || y) c.animate([{ transform: `translate(${x}px,${y}px)` }, { transform: 'none' }], { duration: 340, easing: ease }) }
      else if (was.size || i) c.animate([{ opacity: 0, transform: 'scale(.94)' }, { opacity: 1, transform: 'none' }], { duration: 240, easing: 'ease-out' }); i++
    }
    if (ghosts) for (const [c, r] of was) { if (c.isConnected || !seen(r)) continue; const g = c.cloneNode(true); g.inert = true; g.setAttribute('aria-hidden', 'true'); g.classList.add('ghost'); g.style.cssText = `position:fixed;left:${r.left}px;top:${r.top}px;width:${r.width}px;height:${r.height}px;margin:0;pointer-events:none;z-index:0`; document.body.append(g); const bye = () => g.remove(); g.animate([{ opacity: 1 }, { opacity: 0, transform: 'scale(.94)' }], { duration: 170, easing: 'ease-out', fill: 'forwards' }).finished.then(bye, bye) }
  }

  /* ── вміст вікна їде в бік натиснутої вкладки, висота тягнеться слідом ── */
  const busy = new WeakMap()
  function slide(box, dir, fn) {
    if (off() || !box.offsetWidth) return fn()
    busy.get(box)?.(); const h = box.offsetHeight, w = box.offsetWidth + 24, g = tag('div', 'ghost'); g.inert = true; g.append(...[...box.children].map(c => c.cloneNode(true))); for (const n of g.querySelectorAll('[id]')) n.removeAttribute('id'); g.style.cssText = `position:absolute;inset:0 0 auto;height:${h}px`
    fn(); const H = box.offsetHeight, kids = [...box.children], o = { duration: 380, easing: ease }; box.classList.add('sliding'); box.append(g)
    const all = kids.map(k => k.animate([{ transform: `translateX(${dir * w}px)` }, { transform: 'none' }], o)); all.push(g.animate([{ transform: 'none' }, { transform: `translateX(${-dir * w}px)` }], { ...o, fill: 'forwards' })); if (Math.abs(h - H) > 1) all.push(box.animate([{ height: h + 'px' }, { height: H + 'px' }], o))
    const end = () => { if (busy.get(box) !== end) return; busy.delete(box); all.forEach(a => a.cancel()); g.remove(); box.classList.remove('sliding') }; busy.set(box, end); all.at(-1).finished.then(end, () => {})
  }

  /* ── напис на кнопці міняється, кнопка плавно міняє ширину ── */
  function label(b, t) {
    if (b.textContent === t) return; const w = b.offsetWidth; b.textContent = t; if (off() || !w) return; const W = b.offsetWidth
    b.animate([{ width: w + 'px', color: 'transparent' }, { width: W + 'px', color: 'transparent', offset: .5 }, { width: W + 'px' }], { duration: 260, easing: 'ease-out' })
  }
  const fade = (n, y = 6) => { if (!off()) n.animate([{ opacity: 0, transform: `translateY(${y}px)` }, {}], { duration: 220, easing: 'ease-out' }) }

  /* ── питання: відкрите росте, попереднє складається разом із ним ── */
  const folds = new WeakMap()
  function fold(d, open) {
    const a = d.offsetHeight; folds.get(d)?.cancel(); d.open = true; d.classList.toggle('closing', !open); const top = d.querySelector('summary').offsetHeight + parseFloat(getComputedStyle(d).borderTopWidth) + parseFloat(getComputedStyle(d).borderBottomWidth), b = open ? d.offsetHeight : top
    d.style.overflow = 'clip'; const m = d.animate([{ height: a + 'px' }, { height: b + 'px' }], { duration: 340, easing: ease }); folds.set(d, m); m.finished.then(() => { if (!open) d.open = false; d.classList.remove('closing'); d.style.overflow = ''; folds.delete(d) }, () => {})
  }
  document.addEventListener('click', e => {
    const s = e.target.closest?.('summary'), d = s?.parentNode; if (!d || off()) return; e.preventDefault(); const open = !d.open || d.classList.contains('closing'), n = d.getAttribute('name')
    if (n) { for (const o of document.querySelectorAll(`details[name="${n}"]`)) { o.dataset.name = n; o.removeAttribute('name') } } const g = d.dataset.name
    if (open && g) for (const o of document.querySelectorAll(`details[data-name="${g}"]`)) if (o !== d && o.open && !o.classList.contains('closing')) fold(o, false)
    fold(d, open)
  })
  return { off, soft, pill, watch, flip, slide, label, fade }
})()
