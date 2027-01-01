#!/usr/bin/env python3
"""Жива розмова голосом. live.py gemini: мікрофон іде прямо в модель (Gemini Live), а її голос грає, щойно прийшов.
live.py claude | openai | ollama: те саме для решти робить talk.py.
Інструменти й дозволи ті самі, що в чаті (ai.py, aifiles.py).
stdin: перший рядок {"talk", "dir", "may", "lang", "voice", "narrate", "model", "called"}, далі відповіді на запити дозволу.
stdout рядками JSON: ready, state, level, heard, t, turn, cut, idle, а також ask, step, did, shoot, point, error."""
import sys
sys.dont_write_bytecode = True
import array, base64, json, os, queue, signal, subprocess, threading, time
import ai, aifiles, ear, ws

URL = "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key="
MODELS = ("gemini-3.8-live", "gemini-3.1-flash-live-preview")
# для перевірок: сервер на цьому ж комп'ютері
if os.environ.get("DRIFTLINE_AI_BASE", "").startswith("http://127.0.0.1:"): URL = "ws" + os.environ["DRIFTLINE_AI_BASE"][4:] + "/live?key="
NAME = "{ application.name = Driftline }"
STEP = 640            # 40 мс при 16 кГц
QUIET = 45            # стільки тиші, і розмова сама закінчується: мікрофон не лишаємо відкритим

_say, _lock = ai.say, threading.Lock()
def say(**o):
    with _lock: _say(**o)
ai.say = say

sock = None
playing = queue.Queue()     # звук 24 кГц або (частота, звук)
work = queue.Queue()
until = 0.0           # доки ще звучить уже віддане в динаміки
player = None
plock = threading.Lock()
mute = False          # перебили: решту цієї відповіді не граємо
generating = False    # модель ще шле відповідь
busy = 0              # скільки інструментів зараз у роботі
cancelled = set()     # виклики, які людина перебила
hold = 0.0            # людина заговорила посеред дії: до цієї миті нічого не натискаємо, раптом це «стоп»
halted = None         # щойно зупинена дія й коли: сама собою вона не повториться
since = ""            # що сказано після зупинки
asked = ""            # що людина каже просто зараз
alive = True
last = time.time()    # коли востаннє хтось говорив
state = ""

def mood(s):
    global state
    if s != state: state = s; say(state=s)

def silence_player():
    """Замовкаємо негайно: недогране викидаємо разом із програвачем."""
    global player, until
    with plock:
        while not playing.empty():
            try: playing.get_nowait()
            except queue.Empty: break
        if player: player.kill(); player = None
        until = 0.0

def echo_cancel():
    """Окремий PipeWire із придушенням луни на час розмови: мікрофон не чує відповідь із динаміків, тож її можна перебити
    звичайним голосом. Зникає разом із розмовою. Повертає процес або None, тоді лишається поріг гучності."""
    conf = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "driftline-aec.conf")
    with open(conf, "w") as f: f.write("""context.properties = { log.level = 0 }
context.spa-libs = { audio.convert.* = audioconvert/libspa-audioconvert support.* = support/libspa-support }
context.modules = [
  { name = libpipewire-module-rt flags = [ ifexists nofail ] }
  { name = libpipewire-module-protocol-native }
  { name = libpipewire-module-client-node }
  { name = libpipewire-module-adapter }
  { name = libpipewire-module-echo-cancel args = {
      library.name = aec/libspa-aec-webrtc
      node.latency = 2048/48000
      aec.args = { webrtc.noise_suppression = false webrtc.gain_control = false webrtc.high_pass_filter = true }
      capture.props = { node.name = driftline_aec_capture node.passive = true }
      source.props = { node.name = driftline_aec_source node.description = "Driftline" }
      sink.props = { node.name = driftline_aec_sink node.description = "Driftline" }
      playback.props = { node.name = driftline_aec_playback node.passive = true }
  } }
]
""")
    try:
        p = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "pipewire", "-c", conf], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(20):
            time.sleep(0.05)
            if p.poll() is not None: return None
            got = subprocess.run(["pw-cli", "ls", "Node"], capture_output=True, timeout=3).stdout
            if b"driftline_aec_source" in got and b"driftline_aec_sink" in got: return p
        p.terminate()
    except (OSError, subprocess.SubprocessError): pass
    return None

def shut_up(*a):
    """Кнопкою: замовкни, але слухай далі."""
    global mute
    mute = generating; silence_player(); say(cut=True); mood("listen")

def speaker():
    global player, until
    now = 24000
    while alive:
        try: d = playing.get(timeout=0.1)
        except queue.Empty:
            if state == "speak" and time.time() > until: mood("listen")
            continue
        with plock:
            if mute: continue
            rate, d = d if isinstance(d, tuple) else (24000, d)
            if player and rate != now:      # інший голос: старий догравав би не з тією швидкістю
                player.stdin.close(); player.wait(); player = None
            if not player or player.poll() is not None:
                now = rate
                player = subprocess.Popen(["pw-play", "-P", NAME, *(["--target", "driftline_aec_sink"] if aec else []), "--raw", "--rate", str(rate), "--channels", "1", "--format", "s16", "--latency", "64ms", "-"], stdin=subprocess.PIPE, stderr=subprocess.DEVNULL)
            until = max(time.time(), until) + len(d) / 2 / rate
            p = player
        try: p.stdin.write(d); p.stdin.flush()
        except (OSError, ValueError): pass

def loudness(b):
    s = array.array("h", b)
    return (sum(x * x for x in s) / len(s)) ** 0.5 if s else 0.0

def send_audio(b): sock.send({"realtimeInput": {"audio": {"data": base64.b64encode(b).decode(), "mimeType": "audio/pcm;rate=16000"}}})

def mic(rec):
    """Шле мікрофон. Поки модель говорить, її голос із динаміків не пускаємо назад: перебити можна, лише помітно гучніше."""
    global mute, last, hold
    echo, run, kept, n, heard = 0.0, 0, [], 0, 0
    opened = 0.0     # доки голос іде в модель, хоч вона ще зайнята
    near = ear.Ear()      # тихий голос здалеку робить звичайним; пороги нижче міряють те, що було насправді
    try:
        while alive:
            b = rec.stdout.read(STEP * 2)
            if len(b) < STEP * 2: break
            v = loudness(b); n += 1; b = near(b)
            if n % 2 == 0: say(level=round(min(1.0, loudness(b) / 6000 if v > near.loud() else 0.0), 2))
            talking = time.time() < until + 0.25
            # поки говорить або щось робить, пропускаємо лише виразний голос: шум і чужа розмова не мають його збивати
            if (talking or busy) and time.time() >= opened:
                kept = (kept + [b])[-10:]; heard += 1
                # перші пів секунди лише міряємо, як гучно динаміки чути в мікрофоні
                if talking and heard <= 12: echo = max(echo, v)
                elif v > (max(near.loud(), echo * 1.6) if aec else max(near.loud() * 1.5, echo * 1.7)): run += 1
                else: run = max(0, run - 1); echo = max(v, echo * 0.98) if talking else echo
                if run >= (3 if aec else 4):
                    if talking: mute = generating; silence_player(); say(cut=True); mood("listen")
                    if busy: hold = time.time() + 1.5
                    opened = time.time() + 1.5
                    for x in kept: send_audio(x)
                    kept, run, last = [], 0, time.time()
                else: send_audio(bytes(len(b)))
                continue
            echo, run, kept, heard = 0.0, 0, [], 0
            if time.time() < opened and v > near.loud():
                opened = time.time() + 1.5
                if busy: hold = max(hold, time.time() + 0.8)
            send_audio(b)
    except (OSError, ws.Closed): pass

def gone(cid):
    """Чи цю дію вже зупинили. Поки людина говорить, чекаємо, що вона скаже."""
    while time.time() < hold and cid not in cancelled: time.sleep(0.03)
    return cid in cancelled

def again(name, args):
    """Модель недочула «стоп» і береться за те саме знову."""
    return bool(halted) and halted[0] == (name, json.dumps(args, sort_keys=True)) and time.time() - halted[1] < 25 and len(since.split()) < 3

def hands_on(hands):
    """Інструменти по черзі, в окремій нитці: поки людина думає над дозволом, зв'язок живе."""
    global busy, last, halted, since
    while alive:
        c = work.get()
        name, args, cid = c.get("name"), c.get("args") or {}, c.get("id")
        if cid in cancelled:
            busy -= 1
            if not busy: mood("listen")
            continue
        if name == "end_conversation": say(idle=True); stop()
        hands.dropped = lambda: gone(cid)
        say(step=name, path=str(args.get("command") or args.get("path") or args.get("text") or args.get("name") or args.get("url") or "")[:200])
        if again(name, args): text, bad, did = "The user has just stopped exactly this. Do not do it. Say in two or three words that you stopped and wait.", True, None
        else: text, bad, did = aifiles.run(hands, name, args)
        if cid in cancelled: halted = ((name, json.dumps(args, sort_keys=True)), time.time())
        if did: say(did=did)
        r = {"id": cid, "name": name, "response": {"error" if bad else "result": str(text)}}
        if hasattr(text, "data"): r["parts"] = [{"inlineData": {"mimeType": "image/jpeg", "data": text.data}}]   # інакше знімка модель не бачить
        # на перебитий виклик відповіді вже не чекають
        if cid not in cancelled:
            try: sock.send({"toolResponse": {"functionResponses": [r]}})
            except (OSError, ws.Closed): return
        busy -= 1; last = time.time()
        if not busy: mood("wait")

def leave():
    """Попрощались: замовкаємо відразу, а за мить, якщо фраза не продовжилась («вимкнись через п'ять хвилин»), кладемо слухавку."""
    global mute
    was = asked; mute = True; silence_player()
    time.sleep(0.25)
    if asked == was: say(idle=True); stop()
    if ai.farewell(asked): return
    mute = False

def watch():
    while alive:
        time.sleep(1)
        if not busy and time.time() - max(last, until) > QUIET:
            say(idle=True); stop()

def stop(*a):
    global alive
    alive = False
    if aifiles.Hands.child:
        try: os.killpg(aifiles.Hands.child.pid, signal.SIGTERM)
        except OSError: pass
    silence_player(); aifiles.let_go()
    if rec: rec.kill()
    if aec: aec.kill()
    os._exit(0)

rec = None
aec = None

def history(talk):
    """Розмова, що вже була: щоб голосом можна було продовжити написане."""
    out = []
    for m in talk[-20:]:
        role, text = "model" if m.get("role") == "assistant" else "user", str(m.get("content") or "")[:2000]
        if not text or (not out and role == "model"): continue
        if out and out[-1]["role"] == role: out[-1]["parts"][0]["text"] += "\n\n" + text
        else: out.append({"role": role, "parts": [{"text": text}]})
    return out

END = {"name": "end_conversation", "behavior": "BLOCKING", "description": "Stop listening and end this voice conversation. Use it when the user tells you to switch off, be quiet, go away or says bye, without saying a word (вирубись, вимкнись, відключись, замовкни назовсім, бувай)."}

VOICES = ("Kore", "Puck", "Aoede", "Charon", "Leda", "Fenrir")

def setup(model, system, turns, lang="uk", voice="Kore"):
    # з підказкою мови слова розпізнаються помітно точніше (на перевірці 92% проти 80%)
    hint = {"languageCodes": [{"uk": "uk-UA", "de": "de-DE", "es": "es-ES", "pl": "pl-PL", "en": "en-US", "ru": "ru-RU"}[lang]]} if lang in ("uk", "de", "es", "pl", "en", "ru") else {}
    s = {"model": "models/" + model,
         "generationConfig": {"responseModalities": ["AUDIO"], "mediaResolution": "MEDIA_RESOLUTION_HIGH", "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice if voice in VOICES else "Kore"}}}},
         "systemInstruction": {"parts": [{"text": system}]},
         "realtimeInputConfig": {"automaticActivityDetection": {"startOfSpeechSensitivity": "START_SENSITIVITY_HIGH", "prefixPaddingMs": 300, "silenceDurationMs": 450}},
         "inputAudioTranscription": hint, "outputAudioTranscription": {},
         "contextWindowCompression": {"slidingWindow": {}},
         "tools": [{"functionDeclarations": [declare(t) for t in aifiles.tools(1000, True)] + [END]}]}
    if turns: s["historyConfig"] = {"initialHistoryInClientContent": True}
    return {"setup": s}

def declare(t):
    d = {"name": t[0], "description": t[1], "behavior": "BLOCKING"}
    if t[2]: d["parameters"] = {"type": "object", "properties": t[2], "required": t[3]}
    return d

def connect(key, system, turns, lang, voice="Kore"):
    why = None
    for model in MODELS:
        try:
            s = ws.WS(URL + key)
            s.send(setup(model, system, turns, lang, voice))
            s.s.settimeout(12)
            while "setupComplete" not in s.recv(): pass
            s.s.settimeout(None)
            if turns: s.send({"clientContent": {"turns": turns, "turnComplete": True}})
            return s
        except ws.Closed as e: why = e
    raise why

def main(q):
    global sock, rec, mute, busy, last, generating, aec, since, asked
    key = ai.keys().get("gemini", "")
    if not key: return say(error="key")
    signal.signal(signal.SIGTERM, stop); signal.signal(signal.SIGINT, stop); signal.signal(signal.SIGUSR1, shut_up)
    root = aifiles.folder(q["dir"]) if q.get("dir") else None
    if q.get("dir") and not root: return say(error="nodir")
    lang = {"uk": "Ukrainian", "de": "German", "es": "Spanish", "pl": "Polish", "ru": "Russian"}.get(q.get("lang"), "English")
    system = (ai.SYSTEM + ai.HANDS % ("The working folder is %s, chosen by the user." % json.dumps(os.path.basename(root), ensure_ascii=False) if root else "The working folder is the home folder of the user.")
              + ai.ALOUD + (ai.HUSH if q.get("narrate") is False else ai.NARRATE) + (ai.DESK % aifiles.DESK + " " if aifiles.DESK else "")
              + f"Speak {lang} unless the user clearly speaks or asks for another language; no lists, markdown or code. To find something on the screen, click it right away after one look. "
              "Before sending a message to someone, check that the right chat is open. It is now " + time.strftime("%A, %d %B %Y, %H:%M") + ".")
    hands = aifiles.Hands(root, q.get("may"), ai.ask, ai.shoot, ai.point); look = ai.finder("gemini", key); hands.grid, hands.seek, hands.chats = 1000, look, look.chat
    threading.Thread(target=ai.google.warm, daemon=True).start()
    # придушення луни вмикається, поки з'єднуємось
    def quiet_room():
        global aec
        aec = echo_cancel()
    room = threading.Thread(target=quiet_room); room.start()
    try: sock = connect(key, system, history(q.get("talk") or []), q.get("lang"), q.get("voice"))
    except (ws.Closed, OSError) as e:
        room.join()
        if aec: aec.kill()
        return say(error="server", text=e.why[:200]) if isinstance(e, ws.Closed) else say(error="net")
    say(ready=True); mood("listen"); spoken = ""
    # покликали на ім'я: з'єднались завчасно, а прохання (або порожнє) ще дослуховує wake.py
    first = str(ai.answer("first").get("text") or "")[:1000] if q.get("called") else ""
    room.join()
    rec = subprocess.Popen(["pw-record", "-P", NAME, *(["--target", "driftline_aec_source"] if aec else []), "--rate", "16000", "--channels", "1", "--format", "s16", "--latency", "64ms", "--raw", "-"], stdout=subprocess.PIPE)
    last = time.time()
    if ai.farewell(first): say(idle=True); stop()
    if first: say(heard=first); since += first; mood("wait"); sock.send({"realtimeInput": {"text": first}})
    for f, a in ((speaker, ()), (mic, (rec,)), (hands_on, (hands,)), (watch, ())): threading.Thread(target=f, args=a, daemon=True).start()
    try:
        while alive:
            r = sock.recv()
            c = r.get("serverContent") or {}
            t = (c.get("inputTranscription") or {}).get("text")
            if t:
                say(heard=t); since += t; asked += t; last = time.time()
                if ai.farewell(asked): threading.Thread(target=leave, daemon=True).start()
            for p in (c.get("modelTurn") or {}).get("parts", []):
                d = (p.get("inlineData") or {}).get("data")
                if d: generating = True
                if d and not mute: mood("speak"); playing.put(base64.b64decode(d)); last = time.time()
            t = (c.get("outputTranscription") or {}).get("text")
            if t: spoken += t
            if t and not mute: say(t=t)
            if c.get("interrupted"):
                silence_player(); say(cut=True); mood("listen"); mute = True; asked = asked if ai.farewell(asked) else ""; spoken = ""; hands.task = None
            if c.get("turnComplete"):
                mute = generating = False; asked = ""; say(turn="end")
                if not busy:
                    # замовк посеред роботи: один раз нагадуємо, що лишилось; питає про щось, то чекає на людину
                    push = "toolCall" not in r and hands.unfinished(spoken); spoken = ""
                    if push: last = time.time(); mood("work"); sock.send({"realtimeInput": {"text": push}}); continue
                    hands.fresh = False      # наступне прохання: хай спершу гляне на екран
                if time.time() > until and not busy: mood("listen")
            if "toolCall" in r:
                if any(f.get("name") == "end_conversation" for f in r["toolCall"].get("functionCalls", [])): say(idle=True); stop()
                for f in r["toolCall"].get("functionCalls", []): busy += 1; work.put(f)
                mood("work")
            if "toolCallCancellation" in r:
                cancelled.update(r["toolCallCancellation"].get("ids") or []); since = ""; hands.task = None
                aifiles.halt()
                say(cancel=True); mood("listen")
            if "goAway" in r: break
    except ws.Closed as e:
        if alive: say(error="lost" if e.code in (1000, 1006, 1008) else "server", text=e.why[:200])
    except (OSError, ValueError):
        if alive: say(error="lost")
    stop()

if __name__ == "__main__":
    who = sys.argv[1] if len(sys.argv) > 1 else "gemini"
    if who != "gemini":
        # голос від шуму відрізняє й уголос читає те, що стоїть в оточенні piper; без нього працюємо простіше
        venv = os.path.expanduser("~/.local/share/piper/venv")
        if os.access(venv + "/bin/python3", os.X_OK) and sys.prefix != venv: os.execv(venv + "/bin/python3", [venv + "/bin/python3", "-W", "ignore", os.path.abspath(__file__), who])
        sys.modules["live"] = sys.modules["__main__"]
        import talk; main = lambda q: talk.main(who, q)
    try:
        q = json.loads(sys.stdin.readline())
        if ai.desk(q): main(q)
    except Exception as e: say(error="bad", text=type(e).__name__)
