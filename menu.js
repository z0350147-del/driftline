/* ── живе меню острова: ті самі вкладки, кнопки й розміри, що в оболонці ── */
{
  const I = {
    timer: 'M12 5 A8 8 0 1 0 12.01 5 M12 9 V13 L15 15 M9 2 H15', shot: 'M4 8 H7.5 L9 5.5 H15 L16.5 8 H20 V19 H4 Z M8.5 13 A3.5 3.5 0 1 0 15.5 13 A3.5 3.5 0 1 0 8.5 13', image: 'M4 5 H20 V19 H4 Z M4 16 L9 11 L13 15 L16 12 L20 16',
    apps: 'M4 4 H10 V10 H4 Z M14 4 H20 V10 H14 Z M4 14 H10 V20 H4 Z M14 14 H20 V20 H14 Z', tune: 'M4 7 H20 M4 17 H20 M9 4 V10 M15 14 V20', net: 'M9 3 H15 V9 H9 Z M3 15 H9 V21 H3 Z M15 15 H21 V21 H15 Z M12 9 V12 M6 15 V12 H18 V15',
    bt: 'M7 7 L17 17 L12 21 V3 L17 7 L7 17', shield: 'M12 3 L19.5 6 V11.5 C19.5 16 16.5 19.5 12 21 C7.5 19.5 4.5 16 4.5 11.5 V6 Z M9 12 L11.2 14.2 L15.2 9.8', moon: 'M20 14 A8 8 0 1 1 10 4 A6.5 6.5 0 0 0 20 14 Z',
    sun: 'M8 12 A4 4 0 1 0 16 12 A4 4 0 1 0 8 12 M12 2 V4 M12 20 V22 M2 12 H4 M20 12 H22 M5 5 L6.5 6.5 M17.5 17.5 L19 19 M19 5 L17.5 6.5 M6.5 17.5 L5 19', half: 'M12 3 A9 9 0 1 0 12.01 3 M12 3 V21 M12 7 L16.5 9 M12 12 H21 M12 17 L16.5 15',
    play: 'M8 5 L19 12 L8 19 Z', pause: 'M8 5 V19 M16 5 V19', next: 'M6 5 L15 12 L6 19 Z M18 5 V19', prev: 'M18 5 L9 12 L18 19 Z M6 5 V19', volume: 'M3 9 H7 L12 5 V19 L7 15 H3 Z M15.5 9 Q17.5 12 15.5 15 M18.5 6.5 Q22.5 12 18.5 17.5', mute: 'M3 9 H7 L12 5 V19 L7 15 H3 Z M16 9.5 L21 14.5 M21 9.5 L16 14.5',
    keys: 'M3 6 H21 V18 H3 Z M7 10 H8 M11.5 10 H12.5 M16 10 H17 M8 14 H16', bell: 'M6 17 V11 A6 6 0 0 1 18 11 V17 L20 19 H4 Z M10 21 H14', trash: 'M4 7 H20 M9 7 V4 H15 V7 M6 7 L7 20 H17 L18 7 M10 11 V16 M14 11 V16', clip: 'M8 5 H5 V21 H19 V5 H16 M8 3 H16 V7 H8 Z M8.5 12 H15.5 M8.5 16 H13',
    spark: 'M11 3 C11.7 8.6 13.4 10.3 19 11 C13.4 11.7 11.7 13.4 11 19 C10.3 13.4 8.6 11.7 3 11 C8.6 10.3 10.3 8.6 11 3 Z M19 16 V21 M16.5 18.5 H21.5', send: 'M12 20 V5 M5.5 11.5 L12 5 L18.5 11.5', full: 'M4 9 V4 H9 M15 4 H20 V9 M20 15 V20 H15 M9 20 H4 V15', text: 'M5 7 V5 H19 V7 M12 5 V19 M9 19 H15',
    pipette: 'M14 6.5 L17.5 10 M12.5 8 L4.5 16 V19.5 H8 L16 11.5 M14.5 7 L16.8 4.7 A2 2 0 0 1 19.5 7.4 L17 9.7', rec: 'M12 6 A6 6 0 1 0 12.01 6 Z', back: 'M20 12 H5 M11 6 L5 12 L11 18', head: 'M4 17 V12 A8 8 0 0 1 20 12 V17 M4 14 H7.5 V20 H4 Z M16.5 14 H20 V20 H16.5 Z', mouse: 'M12 3 A6 6 0 0 1 18 9 V15 A6 6 0 0 1 6 15 V9 A6 6 0 0 1 12 3 Z M12 7 V10.5',
    cloud: 'M7 18 H17 A4 4 0 0 0 17 10 A5.5 5.5 0 0 0 6.5 9 A4.5 4.5 0 0 0 7 18 Z', rain: 'M7 15 H17 A3.6 3.6 0 0 0 17 8 A5 5 0 0 0 7.4 7 A4 4 0 0 0 7 15 Z M8.500 18 L7.5 21 M12.500 18 L11.5 21 M16.500 18 L15.5 21'
  }
  const ic = n => `<svg class="ic" viewBox="0 0 24 24" aria-hidden="true"><path d="${I[n]}"/></svg>`
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c])
  const cap = s => s[0].toUpperCase() + s.slice(1)
  const time = s => Math.floor(s / 60) + ':' + two(Math.floor(s % 60))
  const day = n => { const d = new Date(); d.setHours(0, 0, 0, 0); d.setDate(d.getDate() + n); return d }

  const NAMES = [['home', 'Home', 'Головна'], ['calendar', 'Calendar', 'Календар'], ['weather', 'Weather', 'Погода'], ['notes', 'Notifications', 'Сповіщення'], ['pad', 'Notes', 'Нотатки'], ['ai', 'AI', 'ШІ'], ['power', 'Shut down', 'Вимкнення і сон']]
  const SONGS = [['Tide', 'Течія', 210, 'wall'], ['Moonrise', 'Схід місяця', 184, 'wall-sea'], ['Dunes', 'Дюни', 236, 'wall-dawn']]
  const st = { page: 'home', shots: false, rec: false, timer: 0, net: 0, bt: true, vpn: -1, dnd: false, night: false, auto: false, wall: 0, song: 0, on: true, pos: 58, vol: 64, ukr: false, mtab: 0, ntab: 0, out: 0, boost: 5, month: 0, pick: day(0), plans: {}, may: false }
  const NETS = [['Home', 'Вдома', '−48 dBm'], ['Studio', 'Студія', '−61 dBm'], ['Café', 'Кав’ярня', '−74 dBm']]
  const VPNS = [['Home server', 'Домашній сервер', 'WireGuard'], ['Work', 'Робота', 'OpenVPN']]
  const things = [['head', 'Headphones', 'Навушники', 80, true], ['mouse', 'Mouse', 'Мишка', 64, false], ['keys', 'Keyboard', 'Клавіатура', 92, false]]
  let notes = [['T', 'Telegram', 'Olia: Cinema tonight?', 'Оля: Йдемо сьогодні в кіно?', 'just now', 'щойно'], ['M', 'Mail', 'Anna: Slides are ready', 'Анна: Презентація готова', '4 min', '4 хв'], ['D', 'Driftline', 'Screenshot saved', 'Знімок збережено', '12 min', '12 хв']]
  const pads = [{ en: 'Shopping\nCoffee, oranges, batteries', uk: 'Купити\nКава, апельсини, батарейки' }, { en: 'Ideas\nMove the clock widget to the left', uk: 'Ідеї\nПересунути годинник ліворуч' }]
  let pad = 0, chats = [], chat = 0
  const padText = p => p.own ?? L(p.en, p.uk)
  const firstChat = () => ({ title: ['What eats my memory?', 'Що їсть пам’ять?'], msgs: [{ me: 1, t: ['What is eating my memory?', 'Що їсть мою пам’ять?'] }, { t: ['Let me look. I need to run a command:', 'Зараз гляну. Треба виконати команду:'], ask: 'ps aux --sort=-rss | head' }] })
  chats.push(firstChat())

  /* каркас */
  const box = $('#isScreen')
  box.innerHTML = `<div class="mwall"></div><div class="mwarm"></div><div class="mn"><div class="mnin">
    <div class="mhead"><b class="mtime"></b><div class="mdate"><strong></strong><small></small></div><div class="mtools"></div></div>
    <div class="mbar"><div class="mtabs"><i></i><div role="tablist" id="mTabs"></div></div></div>
    <div class="mpage" id="mPage"></div></div></div><div class="mdark" aria-hidden="true"><svg class="logo" viewBox="0 0 100 100"><use href="#logo"/></svg></div>`
  const q = s => box.querySelector(s), qq = s => [...box.querySelectorAll(s)]
  const mn = q('.mn'), inner = q('.mnin'), body = q('#mPage')

  const round = (a, name, label, on, more) => `<div class="mr"><button class="mc" data-a="${a}" ${on === null ? '' : `aria-pressed="${!!on}"`} aria-label="${esc(label)}">${ic(name)}</button>${more ? `<button class="mpill" data-a="${more}" aria-label="${esc(label + ': ' + L('open the list', 'відкрити список'))}"><span>${esc(label)}</span>›</button>` : `<small aria-hidden="true">${esc(label)}</small>`}</div>`
  const key = (a, name, label, main) => `<button class="mk${main ? ' main' : ''}" data-a="${a}" aria-label="${label}">${ic(name)}</button>`
  const seg = (a, list, at) => `<div class="mseg">${list.map((t, i) => `<button data-a="${a}:${i}" aria-pressed="${i === at}">${t}</button>`).join('')}</div>`
  const keys3 = () => `<div class="mkeys">${key('prev', 'prev', L('Previous', 'Попередня'))}${key('play', st.on ? 'pause' : 'play', st.on ? L('Pause', 'Пауза') : L('Play', 'Грати'), 1)}${key('next', 'next', L('Next', 'Наступна'))}</div>`
  const song = () => SONGS[st.song], title = () => L(song()[0], song()[1])
  const art = () => `style="background-image:url(img/${song()[3]}.webp)"`

  const stats = [['CPU', 'Процесор', 14, '46°C'], ['Graphics card', 'Відеокарта', 22, '51°C'], ['Memory', 'Пам’ять', 38, '6.1 GB'], ['Disk', 'Диск', 57, '271 GB']]
  const V = {
    home: () => `<div class="mhome">
      <div class="mbox mgrid">${round('net', 'net', st.net < 0 ? L('offline', 'офлайн') : L(...NETS[st.net]), st.net >= 0, 'go:net')}${round('bt', 'bt', 'Bluetooth', st.bt, 'go:bt')}${round('vpn', 'shield', 'VPN', st.vpn >= 0, 'go:vpn')}${round('dnd', 'moon', L('Do not disturb', 'Не турбувати'), st.dnd)}${round('night', 'sun', L('Night light', 'Нічне світло'), st.night)}${round('auto', 'half', L('Day and night', 'День і ніч'), st.auto)}</div>
      <div class="mbox mplay"><button class="mopen" data-a="go:music" aria-label="${L('Open music', 'Відкрити музику')}"><span class="mart${st.on ? ' on' : ''}" ${art()}></span><span><strong>${title()}</strong><small>Driftline</small></span></button>
        <input class="mr1" data-r="pos" type="range" min="0" max="${song()[2]}" value="${st.pos}" aria-label="${L('Position in the song', 'Місце в пісні')}">${keys3()}</div>
      <label class="mbox mvol"><span class="mfill"><svg viewBox="0 0 200 12" preserveAspectRatio="none" aria-hidden="true"><path d="M0 6q12.500-10 25 0t25 0t25 0t25 0t25 0t25 0t25 0t25 0V12H0Z"/></svg></span><b></b>${ic('volume')}<input data-r="vol" type="range" min="0" max="100" value="${st.vol}" aria-orientation="vertical" aria-label="${L('Volume', 'Гучність')}"></label>
      <div class="mtwo"><div class="mbox">${round('lay', 'keys', st.ukr ? 'Ukrainian' : 'English (US)', null)}</div><div class="mbox">${round('go:sound', 'volume', L('Sound', 'Звук'), null)}</div></div></div>
      <div class="mstats">${stats.map((s, i) => `<div class="mbox"><small>${L(s[0], s[1])}</small><b data-s="${i}">${s[2]}%</b><em>${lang === 'uk' ? s[3].replace('GB', 'ГБ') : s[3]}</em><i><u style="width:${s[2]}%"></u></i></div>`).join('')}</div>
      <div class="mline"><span>${notes.length ? esc(L(notes[0][2], notes[0][3])) : L('No new notifications', 'Нових сповіщень немає')}</span><span>${L('Updates: 0', 'Оновлень: 0')}</span></div>`,
    calendar() {
      const now = day(0), first = new Date(now.getFullYear(), now.getMonth() + st.month, 1), lead = (first.getDay() + 6) % 7, p = st.pick, k = p.toDateString(), list = st.plans[k] ?? []
      const cells = Array.from({ length: 42 }, (_, i) => new Date(first.getFullYear(), first.getMonth(), 1 - lead + i))
      return `<div class="mcal"><div class="mday"><div><b>${p.getDate()}</b><span><strong>${cap(p.toLocaleDateString(loc(), { weekday: 'long' }))}</strong>${cap(p.toLocaleDateString(loc(), { month: 'long' }))} ${p.getFullYear()}</span></div>
        ${list.length ? `<ul>${list.map((t, i) => `<li>${esc(t)}<button data-a="unplan:${i}" aria-label="${L('Delete', 'Видалити')}: ${esc(t)}">×</button></li>`).join('')}</ul>` : `<p>${L('Nothing planned. Type “14:30 call” and the island will remind you in time', 'Справ немає. Напиши «14:30 дзвінок», і острів нагадає вчасно')}</p>`}
        <form data-f="plan"><input name="t" maxlength="40" autocomplete="off" aria-label="${L('New plan', 'Нова справа')}" placeholder="+ ${L('14:30 call', '14:30 дзвінок')}"></form></div>
        <div class="mbox deep mmonth"><header><strong>${cap(first.toLocaleDateString(loc(), { month: 'long' }))} ${first.getFullYear()}</strong><button data-a="month:-1" aria-label="${L('Previous month', 'Попередній місяць')}">‹</button><button data-a="month:0">${L('Today', 'Сьогодні')}</button><button data-a="month:1" aria-label="${L('Next month', 'Наступний місяць')}">›</button></header>
        <div class="mdays">${Array.from({ length: 7 }, (_, i) => `<em>${new Date(2024, 0, 1 + i).toLocaleDateString(loc(), { weekday: 'short' })}</em>`).join('')}${cells.map(d => `<button data-a="day:${d.getTime()}" class="${d.getMonth() !== first.getMonth() ? 'off ' : ''}${d.getDay() % 6 === 0 ? 'rest ' : ''}${+d === +now ? 'now ' : ''}${st.plans[d.toDateString()]?.length ? 'has' : ''}" aria-pressed="${+d === +p}" aria-label="${d.toLocaleDateString(loc(), { day: 'numeric', month: 'long' })}">${d.getDate()}</button>`).join('')}</div></div></div>`
    },
    weather() {
      const h = new Date().getHours(), t = [6, 6, 7, 8, 9, 9, 8, 7], x = i => 27 + i * 68.6, y = v => 110 - (v - 6) * 10
      let d = `M0 ${y(t[0])} L${x(0)} ${y(t[0])}`; for (let i = 1; i < 8; i++) { const m = (x(i - 1) + x(i)) / 2; d += ` C${m} ${y(t[i - 1])} ${m} ${y(t[i])} ${x(i)} ${y(t[i])}` } d += ` L549 ${y(t[7])}`
      const days = [[35, 4, 9, 0], [10, 2, 7, 0], [78, 5, 8, 1], [83, 4, 6, 1], [30, 3, 10, 0], [55, 1, 7, 1]]
      return `<div class="mweat"><div class="mbox deep msky"><strong>${L('Kyiv', 'Київ')}</strong><small>${L('Cloudy', 'Хмарно')}</small><svg class="mcloud" viewBox="0 0 24 24" aria-hidden="true"><path d="${I.cloud}"/></svg><b>6°</b><span>↑ 9°&ensp;↓ 4°</span><div class="mthree"><div><small>${L('Feels like', 'Відчувається')}</small><strong>3°</strong></div><div><small>${L('Humidity', 'Вологість')}</small><strong>81%</strong></div><div><small>${L('Wind', 'Вітер')}</small><strong>${L('8 km/h', '8 км/год')}</strong></div></div></div>
        <div class="mbox deep mhours"><svg viewBox="0 0 549 126" preserveAspectRatio="none" aria-hidden="true"><path class="a" d="${d} V126 H0 Z"/><path class="b" d="${d}"/></svg>${t.map((v, i) => `<div><small>${i ? two((h + i) % 24) + ':00' : L('Now', 'Зараз')}</small>${ic(i > 4 ? 'rain' : 'cloud')}<b style="top:${y(v) - 26}px">${v}°</b></div>`).join('')}</div>
        <div class="mbox deep mweek">${days.map((a, i) => `<div><strong>${i ? cap(day(i).toLocaleDateString(loc(), { weekday: 'long' })) : L('Today', 'Сьогодні')}</strong>${ic(a[3] ? 'rain' : 'cloud')}<small>${a[0]}%</small><span>${a[1]}°</span><i><u style="left:${(a[1] - 1) * 11}%;right:${(10 - a[2]) * 11}%"></u></i><b>${a[2]}°</b></div>`).join('')}</div></div>`
    },
    notes: () => `<div class="mnotes"><div class="mbox deep mbell"><span>${ic('bell')}</span><b>${notes.length || ''}</b><small>${notes.length ? L(`notifications, apps: ${notes.length}`, `сповіщень, програм: ${notes.length}`) : L('All read', 'Усе прочитано')}</small><div><button data-a="dnd" aria-pressed="${st.dnd}">${ic('moon')}${L('Do not disturb', 'Не турбувати')}</button><button data-a="clear" ${notes.length ? '' : 'disabled'}>${ic('trash')}${L('Clear', 'Очистити')}</button></div></div>
      ${notes.length ? `<ul>${notes.map((n, i) => `<li><i>${n[0]}</i><span><strong>${n[1]}</strong><small>${esc(L(n[2], n[3]))}</small></span><small>${L(n[4], n[5])}</small><button data-a="gone:${i}" aria-label="${L('Dismiss', 'Прибрати')}: ${n[1]}">×</button></li>`).join('')}</ul>` : `<div class="mbox deep mnone">${ic('moon')}<strong>${L('It is quiet here', 'Тут тихо')}</strong><small>${L('New notifications will gather here by app', 'Нові сповіщення зберуться тут за програмами')}</small></div>`}</div>`,
    pad: () => `<div class="mpad"><div class="mbox deep mlist"><button class="mnew" data-a="newpad">+&ensp;${L('New note', 'Нова нотатка')}</button>${pads.map((p, i) => `<button data-a="pad:${i}" aria-pressed="${i === pad}">${esc(padText(p).split('\n')[0] || L('Empty', 'Порожня'))}</button>`).join('')}</div>
      <div class="mbox deep mtext">${pads[pad] ? `<textarea data-t="pad" maxlength="600" aria-label="${L('Note', 'Нотатка')}" placeholder="${L('Write something…', 'Напиши щось…')}">${esc(padText(pads[pad]))}</textarea><button data-a="delpad" aria-label="${L('Delete the note', 'Видалити нотатку')}">${ic('trash')}</button>` : `<div class="mnone">${ic('clip')}<small>${L('No notes yet', 'Ще немає нотаток')}</small></div>`}</div></div>`,
    ai() {
      const c = chats[chat], tx = t => esc(Array.isArray(t) ? L(...t) : t)
      return `<div class="mai"><div class="mbox deep mlist"><button class="mnew" data-a="newchat">+&ensp;${L('New chat', 'Нова розмова')}</button>${chats.map((c, i) => `<button data-a="chat:${i}" aria-pressed="${i === chat}">${tx(c.title)}</button>`).join('')}<span class="mmodel">${ic('spark')}${L('Claude, GPT, Gemini, Ollama', 'Claude, GPT, Gemini, Ollama')}</span></div>
        <div class="mbox deep mchat"><div class="mmsgs" aria-live="polite">${c.msgs.length ? c.msgs.map((m, i) => `<div class="${m.me ? 'me' : ''}"><p>${tx(m.t)}</p>${m.ask ? `<div class="mask"><code>${m.ask}</code>${m.done ? `<small>${tx(m.done)}</small>` : `<span><button data-a="allow:${i}" class="yes">${L('Allow', 'Дозволити')}</button><button data-a="always:${i}">${L('Don’t ask again', 'Не питати знову')}</button><button data-a="deny:${i}">${L('No', 'Ні')}</button></span>`}</div>` : ''}</div>`).join('') : `<div class="mnone">${ic('spark')}<small>${L('Ask anything', 'Питай що завгодно')}</small></div>`}</div>
        <form data-f="ai"><input name="t" maxlength="200" autocomplete="off" aria-label="${L('Message', 'Повідомлення')}" placeholder="${L('Write something…', 'Напиши щось…')}"><button aria-label="${L('Send', 'Надіслати')}">${ic('send')}</button></form></div></div>`
    },
    power: () => `<div class="mpower">${[['Sleep', 'Сон'], ['Restart', 'Перезавантажити'], ['Shut down', 'Вимкнути'], ['Log out of Hyprland', 'Вийти з Hyprland']].map((p, i) => `<button data-h="${i}"><strong>${L(...p)}</strong><small>${L('Hold', 'Затисни')}</small></button>`).join('')}</div>`,
    music: () => `<div class="mstage"><div class="mbox deep mdisc"><div class="mring"><svg viewBox="0 0 200 200" aria-hidden="true"><circle class="d" cx="100" cy="100" r="96"/><circle class="t" cx="100" cy="100" r="84"/><circle class="p" cx="100" cy="100" r="84" pathLength="100"/></svg><span class="${st.on ? 'on' : ''}" ${art()}></span></div><strong>${title()}</strong><small>Driftline</small><em></em>${keys3()}</div>
      <div class="mside"><div class="mtop">${seg('mtab', [L('Equalizer', 'Еквалайзер'), L('Sound', 'Звук'), L('Text', 'Текст')], st.mtab)}<button data-a="go:home">${L('Back', 'Назад')}</button></div>
      ${st.mtab === 0 ? `<div class="mbox deep meq"><svg viewBox="0 0 1000 200" preserveAspectRatio="none" aria-hidden="true"><path class="a"/><path class="b"/></svg><div>${freq.map((f, i) => `<label><input data-g="${i}" type="range" min="-12" max="12" step=".5" value="${gains[i]}" aria-orientation="vertical" aria-label="${f} Hz"><span>${f}</span></label>`).join('')}</div></div>
        <label class="mbox deep mboost"><strong>${L('Bass boost', 'Підсилення басу')}</strong><input class="mr1" data-r="boost" type="range" min="0" max="12" step=".5" value="${st.boost}"><span></span></label>
        <div class="mpre">${presets.map((p, i) => `<button data-a="pre:${i}" aria-pressed="${i === preset}">${L(p[0], p[1])}</button>`).join('')}</div>`
      : st.mtab === 1 ? `<div class="mrows">${[['volume', 'Speakers', 'Колонки'], ['head', 'Headphones', 'Навушники']].map((o, i) => `<button data-a="out:${i}" aria-pressed="${st.out === i}">${ic(o[0])}<strong>${L(o[1], o[2])}</strong><small>${st.out === i ? L('Playing here', 'Грає тут') : ''}</small></button>`).join('')}</div><label class="mbox deep mboost"><strong>${L('Volume', 'Гучність')}</strong><input class="mr1" data-r="vol" type="range" min="0" max="100" value="${st.vol}"><span></span></label>`
      : `<div class="mbox deep mnone">${ic('text')}<small>${L('Here the lyrics follow the song, line by line. They come from LRCLIB.', 'Тут текст іде за піснею рядок за рядком. Береться з LRCLIB.')}</small></div>`}</div></div>`,
    net: () => link('net', st.net < 0 ? L('Not connected', 'Не підключено') : L(...NETS[st.net]), st.net < 0 ? L('Wi-Fi is off', 'Wi-Fi вимкнено') : NETS[st.net][2], [L('Networks', 'Мережі'), L('Speed', 'Швидкість'), 'VPN'],
      st.ntab === 0 ? rows(NETS.map((n, i) => ['join:' + i, 'net', L(n[0], n[1]), i === st.net ? L('Connected', 'Підключено') : n[2], i === st.net]))
      : st.ntab === 1 ? `<div class="mspeed"><div class="mbox deep"><small>${L('Download', 'Завантаження')}</small><b></b></div><div class="mbox deep"><small>${L('Upload', 'Віддача')}</small><b></b></div><div class="mbox deep"><strong>${L('Last minute', 'Остання хвилина')}</strong><div>${'<i></i>'.repeat(40)}</div></div></div>`
      : rows(VPNS.map((n, i) => ['tun:' + i, 'shield', L(n[0], n[1]), i === st.vpn ? L('Connected', 'Підключено') : n[2], i === st.vpn]))),
    bt: () => link('bt', 'Bluetooth', st.bt ? L('On', 'Увімкнено') : L('Off', 'Вимкнено'), null, st.bt ? rows(things.map((t, i) => ['dev:' + i, t[0], L(t[1], t[2]), t[4] ? t[3] + '%' : L('Paired', 'Спарено'), t[4]])) : `<div class="mbox deep mnone">${ic('bt')}<small>${L('Turn Bluetooth on to see devices', 'Увімкни Bluetooth, щоб побачити пристрої')}</small></div>`)
  }
  const rows = l => `<div class="mrows">${l.map(r => `<button data-a="${r[0]}" aria-pressed="${r[4]}">${ic(r[1])}<strong>${r[2]}</strong><small>${r[3]}</small></button>`).join('')}</div>`
  const link = (icon, name, sub, tabs, main) => `<div class="mstage"><div class="mbox deep mdisc"><div class="mring"><svg viewBox="0 0 200 200" aria-hidden="true"><circle class="d dw" cx="100" cy="100" r="92"/></svg><span class="glyph">${ic(icon)}</span></div><strong>${name}</strong><small>${sub}</small><div class="mkeys">${key(icon, icon === 'bt' ? 'bt' : 'net', L('On or off', 'Увімкнути чи вимкнути'), (icon === 'bt' ? st.bt : st.net >= 0))}</div></div><div class="mside"><div class="mtop">${tabs ? seg('ntab', tabs, st.ntab) : seg('x', [L('Devices', 'Пристрої')], 0)}<button data-a="go:home">${L('Back', 'Назад')}</button></div>${main}</div></div>`

  /* малювання */
  const tools = () => {
    q('.mtools').classList.toggle('six', st.shots)
    q('.mtools').innerHTML = st.shots
      ? [['cap:area', 'shot', 'Part of screen', 'Частина екрана'], ['cap:full', 'full', 'Full screen', 'Весь екран'], ['cap:text', 'text', 'Text from screen', 'Текст з екрана'], ['cap:color', 'pipette', 'Colour from screen', 'Колір з екрана'], ['cap:rec', 'rec', st.rec ? 'Stop' : 'Record', st.rec ? 'Стоп' : 'Запис', st.rec], ['shots', 'back', 'Back', 'Назад']].map(t => round(t[0], t[1], L(t[2], t[3]), t[4] ?? null)).join('')
      : round('timer', 'timer', st.timer ? st.timer + L(' min', ' хв') : L('Timer', 'Таймер'), st.timer > 0) + [['shots', 'shot', 'Screenshot', 'Знімок екрана'], ['wall', 'image', 'Wallpapers', 'Шпалери'], ['apps', 'apps', 'Apps', 'Програми'], ['prefs', 'tune', 'Settings', 'Налаштування']].map(t => round(t[0], t[1], L(t[2], t[3]), null)).join('')
  }
  const wide = () => ['music', 'net', 'bt'].includes(st.page)
  const SOFT = 'cubic-bezier(.3,.05,.1,1)', LI = 'div:not(.mgone)>ul>li,.mlist [aria-pressed]'
  // частини меню, що можуть змінитися самі: яка, за чим це видно, куди їде
  const text = n => n.textContent, seenAt = { page: 'home', month: 0 }
  const PARTS = [['.mday>div', text], ['.mmonth header strong', text], ['.mday>p,.mnotes>.mnone', () => 1], ['.mbell b', text], ['.mtext', () => pad + '/' + pads.length], ['.mmsgs', () => chat + '/' + chats.length], ['.mside>:last-child', n => n.className],
    ['.mart,.mring>span', n => n.getAttribute('style')], ['.mopen strong,.mdisc strong', text], ['.mdisc small', text], ['.mhead .mr:first-child small', text], ['.mgrid .mr:first-child .mpill span', text], ['.mtwo .mr:first-child small', text], ['.mline span', text]]
  const signs = () => PARTS.map(([s, f]) => { const n = q(s); return n ? f(n) : null })
  function keep(draw) {
    if (Move.off()) { keep_(draw); body.dataset.page = st.page; for (const s of qq('.mseg')) Move.pill(s, '[aria-pressed=true]'); return }
    const page = body.dataset.page, base = body.getBoundingClientRect(), k = base.width / body.offsetWidth || 1, old = new Map(qq(LI).map(n => { const r = n.getBoundingClientRect(); return [n.textContent, { n, x: (r.left - base.left) / k, y: (r.top - base.top) / k, w: n.offsetWidth, h: n.offsetHeight }] }))
    const looks = new Map(qq('[data-a]').map(n => { const c = getComputedStyle(n); return [n.dataset.a, [c.backgroundColor, c.color, n.querySelector('path')?.getAttribute('d')]] })), segs = qq('.mseg').map(s => { const n = s.querySelector('[aria-pressed=true]'); return n && [n.dataset.a.split(':')[0], [n.offsetLeft, n.offsetWidth, n.offsetTop]] }), was = signs(), msgs = qq('.mmsgs>div').length
    const months = q('.mdays') && seenAt.month; keep_(draw); body.dataset.page = st.page; seenAt.month = st.month
    for (const s of qq('.mseg')) { const a = s.querySelector('[aria-pressed=true]')?.dataset.a.split(':')[0]; Move.pill(s, '[aria-pressed=true]', false, page === st.page ? segs.find(x => x?.[0] === a)?.[1] : undefined) }
    if (page !== st.page) return
    for (const n of qq('[data-a]')) {
      if (n.closest('.mseg')) continue; const o = looks.get(n.dataset.a), c = getComputedStyle(n); if (!o) continue
      if (n.hasAttribute('aria-pressed') && o[0] !== c.backgroundColor) n.animate([{ backgroundColor: o[0], color: o[1] }, {}], { duration: 220, easing: 'ease' })
      const d = n.querySelector('path')?.getAttribute('d'); if (d && o[2] && d !== o[2]) n.querySelector('svg').animate([{ opacity: 0, transform: 'scale(.6)' }, {}], { duration: 200, easing: 'ease-out' })
    }
    const now = signs(); PARTS.forEach(([s], i) => { if (now[i] !== null && now[i] !== was[i]) Move.fade(q(s), 5) })
    if (q('.mdays') && months !== st.month) { const d = Math.sign(st.month - months) * 30; for (const n of qq('.mdays button')) n.animate([{ opacity: 0, transform: `translateX(${d}px)` }, {}], { duration: 260, easing: SOFT }) }
    const m = qq('.mmsgs>div'); if (now[5] === was[5]) m.slice(msgs).forEach(n => Move.fade(n, 10))
    const at = body.getBoundingClientRect()
    for (const n of qq(LI)) { const o = old.get(n.textContent), y = (n.getBoundingClientRect().top - at.top) / k; old.delete(n.textContent); if (!o) Move.fade(n); else if (Math.abs(o.y - y) > 1) n.animate([{ transform: `translateY(${o.y - y}px)` }, { transform: 'none' }], { duration: 300, easing: SOFT }) }
    // прибране відлітає вбік, решта тим часом сходиться; при зміні дня чи тексту списки просто міняються
    if (now[0] === was[0]) { let i = 0; for (const { n, x, y, w, h } of old.values()) { if (!n.matches('li')) continue; const g = document.createElement(n.closest('.mday') ? 'div' : 'ul'); g.className = 'mgone ' + n.parentNode.parentNode.className.split(' ')[0]; g.inert = true; g.setAttribute('aria-hidden', 'true'); for (const b of n.querySelectorAll('[data-a]')) b.removeAttribute('data-a'); g.append(n); g.style.cssText = `left:${x}px;top:${y}px;width:${w}px;height:${h}px`; body.append(g); const kill = () => g.remove(); g.animate([{}, { opacity: 0, transform: 'translateX(60px)' }], { duration: 240, delay: i++ * 45, easing: 'ease-in', fill: 'forwards' }).finished.then(kill, kill) } }
  }
  const turn = d => { if (!Move.off()) for (const n of qq('.mside>:not(.mtop)')) n.animate([{ opacity: 0, transform: `translateX(${d * 36}px)` }, {}], { duration: 260, easing: 'cubic-bezier(.2,.6,.2,1)' }) }
  function keep_(draw) { const a = box.contains(document.activeElement) && document.activeElement.dataset.a; draw(); if (a && document.activeElement === document.body) (qq('[data-a]').find(n => n.dataset.a === a) ?? qq('[data-a]').find(n => n.dataset.a.split(':')[0] === a.split(':')[0]) ?? body).focus({ preventScroll: true }) }
  function show(fresh) {
    keep(() => { body.innerHTML = V[st.page](); mn.classList.toggle('mwide', wide()) })
    body.setAttribute('role', wide() ? 'group' : 'tabpanel'); const i = NAMES.findIndex(n => n[0] === st.page)
    if (i >= 0) { body.setAttribute('aria-labelledby', 'mt' + i); body.removeAttribute('aria-label') } else { body.removeAttribute('aria-labelledby'); body.setAttribute('aria-label', q('.mdisc strong').textContent) }
    if (fresh) { const at = p => { const k = NAMES.findIndex(n => n[0] === p); return k < 0 ? 99 : k }; body.style.setProperty('--side', at(st.page) < at(seenAt.page) ? '-26px' : '26px'); seenAt.page = st.page; body.classList.remove('in'); void body.offsetWidth; body.classList.add('in') }
    const m = q('.mmsgs'); if (m) m.scrollTop = m.scrollHeight
    live(); fit()
  }
  const head = () => { const d = new Date(); q('.mtime').textContent = two(d.getHours()) + ':' + two(d.getMinutes()); q('.mdate strong').textContent = cap(d.toLocaleDateString(loc(), { weekday: 'long', day: 'numeric', month: 'long' })); q('.mdate small').textContent = '6°C · ' + L('Cloudy', 'Хмарно') }
  function bar(i) {
    q('.mtabs > i').style.transform = `translateX(${i * 100}%)`
    const t = $('#mTabs').children[i], w = q('.mbar'); if (t && w.scrollWidth > w.clientWidth) w.scrollTo({ left: t.offsetLeft - (w.clientWidth - t.offsetWidth) / 2, behavior: moving ? 'smooth' : 'auto' })
  }
  function names() { tabs($('#mTabs'), NAMES.map(n => L(n[1], n[2])), i => { bar(i); if (st.page !== NAMES[i][0]) { st.page = NAMES[i][0]; show(true) } }, Math.max(0, NAMES.findIndex(n => n[0] === st.page)), 'mt'); $$('#mTabs button').forEach(b => b.setAttribute('aria-controls', 'mPage')) }
  function go(p) {
    st.ntab = p === 'vpn' ? 2 : 0; if (p === 'sound') st.mtab = 1; else if (p === 'music') st.mtab = 0
    st.page = { vpn: 'net', sound: 'music' }[p] ?? p; show(true); if (!wide()) names()
    if (document.activeElement === body) (wide() ? qq('.mtop button').pop() : $('#mTabs [aria-selected=true]')).focus({ preventScroll: true })
  }
  // меню має справжній розмір 908 і зменшується цілим; на вузькому екрані перекладається
  function fit() {
    const w = box.clientWidth, slim = w < 780, k = slim ? 1 : Math.min(1, (w - 28) / 908)
    box.classList.toggle('slim', slim); box.style.setProperty('--k', k); mn.style.height = inner.offsetHeight + 'px'
  }
  new ResizeObserver(fit).observe(box); new ResizeObserver(fit).observe(inner)

  // те, що змінюється саме: пісня, гучність, швидкість
  function live() {
    const v = q('.mvol'); if (v) { v.style.setProperty('--v', st.vol / 100); v.querySelector('b').textContent = st.vol + '%'; v.classList.toggle('low', st.vol < 14) }
    for (const r of qq('input[data-r]')) { const x = st[r.dataset.r]; if (+r.value !== Math.round(x * 2) / 2) r.value = x; r.style.setProperty('--p', (r.value - r.min) / (r.max - r.min) * 100 + '%') }
    const b = q('.mboost span'); if (b) b.textContent = st.mtab ? st.vol + '%' : '+' + st.boost.toFixed(1)
    const p = q('.mring .p'); if (p) { p.setAttribute('stroke-dasharray', st.pos / song()[2] * 100 + ' 200'); q('.mdisc em').textContent = time(st.pos) + ' / ' + time(song()[2]) }
  }
  function skip(n) { st.song = (st.song + n + SONGS.length) % SONGS.length; st.pos = 0; show() }
  const speeds = Array(40).fill(0)
  function pulse() {
    if (st.on && moving && (st.pos += 1) >= song()[2]) { st.song = (st.song + 1) % SONGS.length; st.pos = 0; if (['home', 'music'].includes(st.page)) show() }
    head()
    stats.slice(0, 3).forEach((s, i) => { if (moving) s[2] = clamp(Math.round(s[2] + (Math.random() - .5) * [14, 10, 2][i]), 4, 70); const b = q(`[data-s="${i}"]`); if (b) { b.textContent = s[2] + '%'; b.parentNode.querySelector('u').style.width = s[2] + '%' } })
    speeds.push(st.net < 0 ? 0 : Math.random() ** 2 * 9 + .4); speeds.shift()
    const sp = q('.mspeed'); if (sp) { const u = L(' MB/s', ' МБ/с'), [a, b] = sp.querySelectorAll('b'); a.textContent = speeds[39].toFixed(1) + u; b.textContent = (speeds[39] / 7).toFixed(1) + u; sp.querySelectorAll('i').forEach((n, i) => n.style.height = 4 + speeds[i] * 22 + 'px') }
    live()
  }
  let shown = false; new IntersectionObserver(([e]) => { shown = e.isIntersecting }).observe(box)
  setInterval(() => { if (shown && !document.hidden) pulse() }, 1000)

  // еквалайзер у меню й великий нижче на сторінці мають одні значення
  const seenG = [...gains]
  loop(box, () => {
    const s = q('.meq'); if (!s) return
    const y = g => 7 + (1 - (g + 12) / 24) * 186, held = document.activeElement
    seenG.forEach((g, i) => seenG[i] = !moving || s.dataset.held || Math.abs(gains[i] - g) < .03 ? gains[i] : g + (gains[i] - g) * .16)
    const p = seenG.map((g, i) => [50 + i * 100, y(g)]); let d = `M0 ${p[0][1]} L${p[0]}`
    for (let i = 1; i < 10; i++) { const m = (p[i - 1][0] + p[i][0]) / 2; d += ` C${m} ${p[i - 1][1]} ${m} ${p[i][1]} ${p[i]}` } d += ` L1000 ${p[9][1]}`
    s.querySelector('.b').setAttribute('d', d); s.querySelector('.a').setAttribute('d', d + ' V200 H0 Z')
    s.querySelectorAll('input').forEach((r, i) => { const v = Math.round(seenG[i] * 2) / 2; if (+r.value !== v) r.value = v })
    qq('.mpre button').forEach((b, i) => { if ((b.getAttribute('aria-pressed') === 'true') !== (i === preset)) b.setAttribute('aria-pressed', i === preset) })
  })
  const eqDraw = () => loops.forEach(l => l.wake())

  function dark(i) {
    const n = q('.mdark'); n.classList.add('on'); play('lock')
    setTimeout(() => { n.classList.remove('on'); play('unlock'); tell(I.moon, i ? L('Just a site, still on', 'Це лише сайт, усе працює') : L('Good morning', 'Доброго ранку')) }, 1900)
  }

  /* дії */
  const flip = (k, then) => { st[k] = !st[k]; play(st[k] ? 'on' : 'off'); then?.(); show() }
  const A = {
    go, x() {}, timer() { st.timer = (st.timer + 5) % 35; keep(tools); if (st.timer) tell(I.timer, L('Timer', 'Таймер'), st.timer + L(' min', ' хв')) },
    shots() { st.shots = !st.shots; keep(tools); if (!Move.off()) qq('.mtools .mr').forEach(n => n.animate([{ opacity: 0, transform: `translateX(${st.shots ? 30 : -30}px)` }, {}], { duration: 260, easing: 'cubic-bezier(.2,.6,.2,1)' })); if (document.activeElement === body) q('.mtools button').focus({ preventScroll: true }) },
    wall() {
      st.wall = (st.wall + 1) % 3; const n = q('.mwall:not(.up)'), src = `img/${SONGS[st.wall][3]}.webp`, im = new Image(), at = st.wall; im.src = src
      im.decode().catch(() => {}).then(() => {
        if (at !== st.wall) return; if (Move.off()) { n.style.backgroundImage = `url(${src})`; return }
        qq('.mwall.up').forEach(u => u.remove()); const up = n.cloneNode(); up.classList.add('up'); up.style.backgroundImage = `url(${src})`; n.after(up)
        const end = () => { if (!up.isConnected) return; n.style.backgroundImage = up.style.backgroundImage; up.remove() }; up.animate([{ opacity: 0, transform: 'scale(1.04)' }, {}], { duration: 500, easing: 'ease-out' }).finished.then(end, () => {})
      })
    },
    apps() { tell(I.apps, L('Apps', 'Програми'), 'SUPER + D') }, prefs() { tell(I.tune, L('Settings', 'Налаштування'), 'SUPER + ,') },
    cap(k) {
      if (k === 'area') $('#shot').scrollIntoView({ behavior: moving ? 'smooth' : 'auto', block: 'center' })
      else if (k === 'full') { box.classList.remove('snap'); void box.offsetWidth; box.classList.add('snap'); tell(I.shot, L('Screenshot saved', 'Знімок збережено')) }
      else if (k === 'text') tell(I.text, L('Text copied', 'Текст скопійовано'))
      else if (k === 'color') tell(I.pipette, L('Colour copied', 'Колір скопійовано'), getComputedStyle(root).getPropertyValue('--accent').trim())
      else { st.rec = !st.rec; keep(tools); tell(I.rec, st.rec ? L('Recording', 'Іде запис') : L('Recording saved', 'Запис збережено')) }
    },
    net() { st.net = st.net < 0 ? 0 : -1; play(st.net < 0 ? 'off' : 'on'); show() }, bt() { flip('bt') }, vpn() { st.vpn = st.vpn < 0 ? 0 : -1; play(st.vpn < 0 ? 'off' : 'on'); show() },
    dnd() { flip('dnd') }, night() { flip('night', () => box.classList.toggle('warm', st.night)) }, auto() { flip('auto') }, lay() { st.ukr = !st.ukr; show() },
    play() { st.on = !st.on; show() }, next() { skip(1) }, prev() { st.pos > 5 ? (st.pos = 0, live()) : skip(-1) },
    mtab(i) { const d = Math.sign(i - st.mtab); st.mtab = +i; show(); turn(d); eqDraw() }, ntab(i) { const d = Math.sign(i - st.ntab); st.ntab = +i; show(); turn(d); if (st.ntab === 1) pulse() }, out(i) { st.out = +i; show() }, pre(i) { setPreset(+i); eqDraw() },
    join(i) { st.net = +i === st.net ? -1 : +i; show(); if (st.net >= 0) tell(I.net, L(...NETS[i]), L('Connected', 'Підключено')) },
    tun(i) { st.vpn = +i === st.vpn ? -1 : +i; show(); if (st.vpn >= 0) tell(I.shield, L(...VPNS[i]), 'VPN') },
    dev(i) { const t = things[i]; t[4] = !t[4]; play(t[4] ? 'plug' : 'unplug'); show(); tell(I[t[0]], L(t[1], t[2]), t[4] ? t[3] + '%' : L('Off', 'Вимкнено')) },
    month(n) { if (+n) st.month += +n; else { st.month = 0; st.pick = day(0) } show() }, day(t) { st.pick = new Date(+t); const n = day(0); st.month = (st.pick.getFullYear() - n.getFullYear()) * 12 + st.pick.getMonth() - n.getMonth(); show() },
    unplan(i) { st.plans[st.pick.toDateString()].splice(i, 1); show() },
    clear() { notes = []; show() }, gone(i) { notes.splice(i, 1); show() },
    pad(i) { pad = +i; show() }, newpad() { pads.unshift({ own: '' }); pad = 0; show(); q('textarea').focus({ preventScroll: true }) }, delpad() { pads.splice(pad, 1); pad = Math.max(0, pad - 1); show() },
    chat(i) { chat = +i; show() }, newchat() { chats.unshift({ title: ['New chat', 'Нова розмова'], msgs: [] }); chat = 0; show(); q('[data-f=ai] input').focus({ preventScroll: true }) },
    allow(i) { answer(+i, ['Allowed once', 'Дозволено раз']) }, always(i) { answer(+i, ['Allowed, won’t ask again', 'Дозволено, більше не питатиме']) }, deny(i) { answer(+i, ['Not allowed', 'Не дозволено'], true) }
  }
  function say(c, t) { setTimeout(() => { c.msgs.push({ t }); if (st.page === 'ai' && chats[chat] === c) show() }, moving ? 650 : 0) }
  function answer(i, done, no) { const c = chats[chat]; c.msgs[i].done = done; show(); say(c, no ? ['Fine, I ran nothing.', 'Гаразд, нічого не запускав.'] : ['The browser: 2.1 GB in 14 tabs. The rest is small.', 'Браузер: 2,1 ГБ на 14 вкладок. Решта дрібниці.']) }
  box.addEventListener('click', e => {
    const b = e.target.closest('[data-a]'); if (!b) return
    const [a, v] = b.dataset.a.split(':'); if (!['net', 'bt', 'vpn', 'dnd', 'night', 'auto', 'dev'].includes(a)) play('tick'); A[a](v)
  })
  // правий клац по колу мережі відкриває список, як у меню
  box.addEventListener('contextmenu', e => { const b = e.target.closest('.mhome .mc'), p = { net: 'net', bt: 'bt', vpn: 'vpn' }[b?.dataset.a]; if (p) { e.preventDefault(); go(p) } })
  box.addEventListener('input', e => {
    const t = e.target
    if (t.dataset.r) { st[t.dataset.r] = +t.value; live() }
    else if (t.dataset.g) { t.closest('.meq').dataset.held = 1; setGain(+t.dataset.g, +t.value); eqDraw() }
    else if (t.dataset.t) { pads[pad].own = t.value; const b = qq('.mlist [data-a^="pad:"]')[pad]; b.textContent = t.value.split('\n')[0] || L('Empty', 'Порожня') }
  })
  box.addEventListener('change', e => { if (e.target.dataset.g) delete e.target.closest('.meq').dataset.held })
  box.addEventListener('submit', e => {
    e.preventDefault(); const f = e.target, t = f.elements.t.value.trim(); if (!t) return
    if (f.dataset.f === 'plan') { (st.plans[st.pick.toDateString()] ??= []).push(t); show(); q('[data-f=plan] input').focus({ preventScroll: true }) }
    else {
      const c = chats[chat]; if (!c.msgs.length) c.title = t
      c.msgs.push({ me: 1, t }); show(); q('[data-f=ai] input').focus({ preventScroll: true })
      say(c, ['This is only a demo on the site, no AI behind it. In Driftline you add your own key and get a real answer.', 'Це лише показ на сайті, без ШІ. У Driftline додаєш свій ключ і маєш справжню відповідь.'])
    }
  })
  // вимкнення: треба затиснути
  let holdT = 0
  const start = b => { if (holdT) return; b.classList.add('hold'); holdT = setTimeout(() => { stop(); dark(+b.dataset.h) }, 900) }
  const stop = () => { clearTimeout(holdT); holdT = 0; qq('.hold').forEach(n => n.classList.remove('hold')) }
  box.addEventListener('pointerdown', e => { const b = e.target.closest('[data-h]'); if (b && !e.button) start(b) })
  for (const n of ['pointerup', 'pointercancel', 'blur']) addEventListener(n, stop)
  box.addEventListener('pointerout', e => { if (e.target.closest('[data-h]') && !e.target.closest('[data-h]').contains(e.relatedTarget)) stop() })
  box.addEventListener('keydown', e => { const b = e.target.closest('[data-h]'); if (b && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); if (!e.repeat) start(b) } })
  box.addEventListener('keyup', e => { if (e.key === 'Enter' || e.key === ' ') stop() })

  const all = () => { head(); tools(); names(); show(); eqDraw() }
  redraw.push(all); all(); document.fonts?.ready.then(fit)
}
