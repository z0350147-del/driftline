"""Жива розмова для Claude, OpenAI й Ollama: у них немає того, що є в Gemini Live, тому збираємо самі.
Мікрофон → чи це голос (silero) → слова (whisper на цьому ПК, для OpenAI його ж сервер) → модель з усіма інструментами чату →
читаємо вголос, щойно готове перше речення (piper або голос OpenAI). Перебити можна будь-коли: заговорив, і все зупиняється.
Рядки для вікна ті самі, що в live.py."""
import io, json, os, queue, re, socket, subprocess, sys, threading, time, urllib.request, wave
import ai, aifiles, ear, listen, live as L, say as mouth

STEP, RATE = listen.STEP, listen.RATE
PAUSE = 15            # 0,5 с тиші, і фраза закінчена
STOP = {"стоп", "стій", "зупинись", "зупини", "досить", "хватит", "чекай", "зачекай", "почекай", "підожди", "не треба", "відміна", "скасуй", "стой", "подожди", "stop", "wait", "halt", "cancel", "stopp", "para", "czekaj", "замовкни", "тихо"}
BYE = {"вирубись", "вимкнись", "відключись", "виключись", "бувай", "до побачення", "па па", "на сьогодні все", "goodbye", "bye", "bye bye", "tschüss", "adiós", "pa pa"}
# whisper вигадує це з тиші
GHOST = re.compile(r"^(дякую за (перегляд|увагу)|субтитр|продовження (слідує|буде)|редактор субтитрів|thanks for watching|thank you for watching|\W*$)", re.I)

key = model = ""; who = ""; lang = "en"
history, turn, box = [], None, {}
words = queue.Queue()       # речення, які треба прочитати
one = threading.Lock()      # дії на комп'ютері завжди по одній
here = threading.local()
stopped = 0.0         # коли зупинили роботу посередині
OK = {"uk": "Зупинився.", "de": "Gestoppt.", "es": "Parado.", "pl": "Zatrzymane.", "ru": "Остановился."}


class Cut(BaseException):
    """Людина перебила: ця відповідь уже нікому не потрібна."""


class Turn:
    def __init__(self): self.dead, self.text, self.rest, self.did, self.bad, self.first = False, "", "", [], None, True


def norm(t): return re.sub(r"\s+", " ", re.sub(r"[^\w\s]", " ", t.lower())).strip()


def out(**o):
    """Усе, що каже ai.py: текст ще й читаємо вголос, решту передаємо вікну."""
    t = getattr(here, "turn", None)
    if t is None: return L.say(**o)
    if t.dead and o.get("shoot") is not False and "point" not in o and "hand" not in o: raise Cut
    if "t" in o:
        t.text += o["t"]; t.rest += o["t"]; L.say(**o); chop(t)
    elif "turn" in o: chop(t, True); t.text += "\n\n" if t.text else ""      # далі буде: сказане до дії читаємо одразу
    elif "done" in o: pass
    elif "error" in o: t.bad = o
    else:
        if o.get("shoot") is True: box.pop("shoot", None)
        if "did" in o: t.did.append(o["did"])
        if "step" in o: chop(t, True); L.mood("work")
        L.say(**o)


def answer(want):
    """Відповіді вікна читає одна нитка, тут чекаємо на свою."""
    t = getattr(here, "turn", None)
    while True:
        if want in box: return box.pop(want)
        if t and t.dead: raise Cut
        time.sleep(0.01)


def reader():
    for l in sys.stdin:
        try: d = json.loads(l)
        except ValueError: continue
        if isinstance(d, dict) and d.get("ask") == "first":      # покликали на ім'я й одразу попросили
            if d.get("text"): L.mood("wait"); said.put(str(d["text"])[:1000])
        elif isinstance(d, dict) and "ask" in d: box[d["ask"]] = d
    L.stop()


def chop(t, all_=False):
    """Ріжемо на речення, щойно вони готові. Найперший шматок може бути й коротший: щоб озватись швидше."""
    while True:
        m = re.search(r"[.!?…:]+[\"»)]*\s|\n+", t.rest) or (t.first and re.search(r"(?<=.{24}),\s", t.rest, re.S)) or (len(t.rest) > 160 and re.search(r"(?<=.{80})[,;]?\s", t.rest, re.S)) or None
        if not m: break
        # відкритий блок коду вголос не читаємо, чекаємо на його кінець
        if t.rest[:m.end()].count("```") % 2:
            end = t.rest.find("```", t.rest.find("```") + 3)
            if end < 0: break
            t.rest = t.rest[:t.rest.find("```")] + " " + t.rest[end + 3:]; continue
        put(t, t.rest[:m.end()]); t.rest = t.rest[m.end():]
    if all_ and t.rest.strip(): put(t, t.rest); t.rest = ""


def put(t, s):
    s = mouth.plain(s)
    if re.search(r"\w", s): t.first = False; words.put((t, s))


# ── голос ──
voices = {}
def piper(text):
    """Голос на цьому ПК; модель тримаємо в пам'яті."""
    from piper import PiperVoice, SynthesisConfig
    code = "uk" if re.search("[а-яіїєґ]", text, re.I) else "en"
    if code not in voices:
        v = mouth.voice(code) or mouth.voice("en") or mouth.voice("uk")
        if not v: return
        voices[code] = (PiperVoice.load(v[0]), SynthesisConfig(speaker_id=int(v[1][1]) if v[1] else None))
    v, conf = voices[code]
    for c in v.synthesize(text.lower() if code == "uk" else text, conf): yield c.sample_rate, c.audio_int16_bytes


def cloud(text):
    """Голос OpenAI; без нього читає piper."""
    with ai.call("openai", "/audio/speech", key, {"model": "gpt-4o-mini-tts", "voice": mouth.chosen("aiToneOpen", mouth.OPENAI) or "coral", "input": text, "response_format": "pcm"}, 15) as r:
        while True:
            b = r.read(9600)
            if not b: return
            if len(b) % 2: b += r.read(1)
            yield 24000, b


def speak():
    ways = [cloud, piper] if who == "openai" else [piper]
    while L.alive:
        t, text = words.get()
        for way in list(ways):
            if t.dead: break
            some = False
            try:
                for rate, d in way(text):
                    if t.dead: break
                    some = True
                    L.playing.put((rate, d))
                    if L.state != "work" or not L.busy: L.mood("speak")
                break
            except Exception as e:      # не вийшло: наступний спосіб, а ні одного, то лишається текст
                aifiles.trace("voice", way.__name__, type(e).__name__)
                if some: break
                ways.remove(way)


# ── слух ──
def whisper(raw):
    b = io.BytesIO()
    with wave.open(b, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(raw)
    return b.getvalue()


def form(url, wav, head, wait, **fields):
    mark = "driftline" + os.urandom(8).hex(); body = b""
    for k, v in fields.items(): body += f'--{mark}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
    body += f'--{mark}\r\nContent-Disposition: form-data; name="file"; filename="a.wav"\r\nContent-Type: audio/wav\r\n\r\n'.encode() + wav + f"\r\n--{mark}--\r\n".encode()
    with ai.web.open(urllib.request.Request(url, body, dict(head, **{"Content-Type": "multipart/form-data; boundary=" + mark})), timeout=wait) as r: return r.read().decode("utf-8", "replace")


def ears(raw):
    wav = whisper(raw); tail = " ".join(m["content"] for m in history[-2:])[-200:]
    if who == "openai":
        try: return json.loads(form(ai.BASE["openai"] + "/audio/transcriptions", wav, {"Authorization": "Bearer " + key, "User-Agent": "driftline"}, 10, model="gpt-4o-mini-transcribe", language=lang))["text"]
        except (OSError, ValueError, KeyError): aifiles.trace("ears", "openai", "failed")
    # вікно слуху за довжиною фрази: коротке розпізнається втричі швидше
    ctx = min(1500, max(512, int(len(raw) / 2 / RATE * 50) + 192) // 64 * 64)
    return form("http://127.0.0.1:%d/inference" % PORT, wav, {}, 30, language=lang, response_format="text", audio_ctx=ctx, prompt=tail)


PORT = 0
def brain():
    import shutil
    global PORT
    home = os.path.expanduser("~")
    m = os.path.join(home, ".local/share/whisper/model.bin")
    server = shutil.which("whisper-server") or os.path.join(home, ".local/bin/whisper-server")
    if not os.path.exists(m): return False
    with socket.socket() as f: f.bind(("127.0.0.1", 0)); PORT = f.getsockname()[1]
    try: p = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", server, "-m", m, "--host", "127.0.0.1", "--port", str(PORT), "-nt"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError: return False
    for _ in range(100):
        time.sleep(0.1)
        if p.poll() is not None: return False
        try: form("http://127.0.0.1:%d/inference" % PORT, whisper(bytes(RATE)), {}, 20, response_format="text", audio_ctx=512); return True      # перший раз найдовший, хай мине зараз
        except OSError: pass
    return False


def interrupt():
    """Зупиняємо все, що робиться й говориться."""
    global turn, stopped
    t, turn = turn, None
    if t: stopped = time.time()
    talking = time.time() < L.until
    if t: t.dead = True; aifiles.halt()
    while not words.empty():
        try: words.get_nowait()
        except queue.Empty: break
    L.silence_player()
    if t or talking: L.say(cancel=True); L.say(cut=True)
    L.busy = 0


def hearing(rec):
    voice = listen.neural() or listen.volume()
    got, on, quiet, run, echo, n, near = [], False, 0, 0, 0.0, 0, ear.Ear()
    while L.alive:
        b = rec.stdout.read(STEP * 2)
        if len(b) < STEP * 2: break
        v = listen.rms(b); n += 1; b = near(b)
        if n % 2 == 0: L.say(level=round(min(1.0, listen.rms(b) / 6000 if v > near.loud() else 0.0), 2))
        is_ = voice(b); got.append(b)
        if time.time() < L.until + 0.2:
            # сама відповідь із динаміків: перебити можна лише гучніше за неї
            if not on:
                loud = v > (max(near.loud(), echo * 1.6) if L.aec else max(near.loud() * 1.5, echo * 1.8))
                if not loud: echo = max(v, echo * 0.98)
                is_ = is_ and loud
        else: echo = 0.0
        run = run + 1 if is_ else max(0, run - 1); quiet = 0 if is_ else quiet + 1
        if not on:
            got = got[-22:]
            if run >= 4:      # 0,13 с голосу: «стоп» коротке
                on, quiet = True, 0; L.last = time.time()
                if turn or time.time() < L.until: interrupt()
                L.mood("listen")
        elif quiet >= PAUSE or len(got) > 60 * RATE / STEP:
            raw, got, on, run = b"".join(got), [], False, 0
            L.last = time.time(); L.mood("wait"); said.put(raw)
    L.stop()


said = queue.Queue()
def thinking(q):
    """Одна фраза, одна відповідь. Нова фраза приходить уже після interrupt()."""
    global turn
    while L.alive:
        raw = said.get()
        try: text = re.sub(r"\[[^\]]*\]|\([^)]*\)", "", raw if isinstance(raw, str) else ears(raw)).strip()
        except (OSError, ValueError): L.say(error="net"); L.stop()
        if not text or GHOST.match(text):
            if not turn: L.mood("listen")
            continue
        if not isinstance(raw, str): aifiles.trace("heard", len(raw) // (RATE * 2), "s")
        L.say(heard=text); w = norm(text)
        if w in BYE or ai.farewell(text): L.say(idle=True); L.stop()
        # одне коротке слово посеред роботи може бути лише «стоп», навіть якщо розчулось інакше
        if w in STOP or (time.time() - stopped < 10 and len(w.split()) < 2):
            history.append({"role": "user", "content": text}); s = OK.get(lang, "Stopped."); history.append({"role": "assistant", "content": s})
            L.say(t=s); put(Turn(), s); L.say(turn="end"); L.mood("listen"); continue
        if not said.empty(): history.append({"role": "user", "content": text}); continue      # уже договорює далі
        history.append({"role": "user", "content": text})
        turn = Turn(); L.busy = 1; threading.Thread(target=reply, args=(turn, q), daemon=True).start()


def merged():
    """Репліки по черзі: дві однакові поспіль зливаємо."""
    l = []
    for m in history[-30:]:
        if not m["content"] or (not l and m["role"] == "assistant"): continue
        if l and l[-1]["role"] == m["role"]: l[-1] = dict(m, content=l[-1]["content"] + "\n\n" + m["content"])
        else: l.append(dict(m))
    return l


def reply(t, q):
    global turn
    here.turn = t
    extra = ai.ALOUD + (ai.HUSH if q.get("narrate") is False else ai.NARRATE) + "It is now " + time.strftime("%A, %d %B %Y, %H:%M") + "."
    try:
        try: ai.chat(who, key, model, merged(), q.get("dir"), q.get("may"), lang, extra, lambda: t.dead)
        except Cut: raise
        except Exception as e: ai.failed(who, e)
        chop(t, True)
    except Cut: pass
    finally: here.turn = None
    text = t.text.strip()
    if t.did: text = (text + "\n\n[Driftline: what you did in this reply: " + "; ".join(d["kind"] + " " + d["path"] for d in t.did) + "]").strip()
    if t.dead: text = (text + "\n\n[The user interrupted you here. Do not continue or repeat this unless asked again.]").strip()
    if text: history.append({"role": "assistant", "content": text})
    if t.dead or turn is not t: return
    if t.bad: L.say(**t.bad); time.sleep(0.2); L.stop()
    turn = None; L.busy = 0; L.last = time.time(); L.say(turn="end")
    L.mood("listen" if words.empty() and time.time() > L.until and L.playing.empty() else "speak")


def main(by, q):
    global who, key, model, lang
    who, key, model = by, ai.keys().get(by, ""), q["model"]
    lang = q.get("lang") if q.get("lang") in ("uk", "en", "de", "es", "pl", "ru") else "en"
    if who != "ollama" and not key: return L.say(error="key")
    if q.get("dir") and not aifiles.folder(q["dir"]): return L.say(error="nodir")
    for s in (L.signal.SIGTERM, L.signal.SIGINT): L.signal.signal(s, L.stop)
    L.signal.signal(L.signal.SIGUSR1, lambda *a: (interrupt(), L.mood("listen")))
    history.extend({"role": m["role"], "content": str(m.get("content") or "")[:4000]} for m in q.get("talk") or [] if m.get("role") in ("user", "assistant"))
    ai.say, ai.answer = out, answer
    run = aifiles.run
    def guarded(*a):
        with one:
            t = here.turn
            if t.dead: raise Cut
            got = run(*a)
            if t.dead: raise Cut
            return got
    aifiles.run = guarded

    L.aec = L.echo_cancel()
    # OpenAI чує сам, тож whisper йому не обов'язковий
    if not brain() and who != "openai": return L.say(error="ears")
    L.rec = subprocess.Popen(["pw-record", "-P", L.NAME, *(["--target", "driftline_aec_source"] if L.aec else []), "--rate", str(RATE), "--channels", "1", "--format", "s16", "--latency", "64ms", "--raw", "-"], stdout=subprocess.PIPE)
    L.say(ready=True); L.mood("listen"); L.last = time.time()
    for f, a in ((reader, ()), (L.speaker, ()), (speak, ()), (thinking, (q,)), (L.watch, ())): threading.Thread(target=f, args=a, daemon=True).start()
    threading.Thread(target=lambda: list(piper("так." if lang == "uk" else "ok.")) if who != "openai" else None, daemon=True).start()      # голос теж прогріваємо
    hearing(L.rec)
