#!/usr/bin/env python3
"""Жива розмова голосом із Gemini Live: мікрофон іде прямо в модель, а її голос грає, щойно прийшов.
Інструменти й дозволи ті самі, що в чаті (ai.py, aifiles.py).
stdin: перший рядок {"talk", "dir", "may", "lang"}, далі відповіді на запити дозволу.
stdout рядками JSON: ready, state, level, heard, t, turn, cut, idle, а також ask, step, did, shoot, point, error."""
import sys
sys.dont_write_bytecode = True
import array, base64, json, os, queue, signal, subprocess, threading, time
import ai, aifiles, ws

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
playing = queue.Queue()
work = queue.Queue()
until = 0.0           # доки ще звучить уже віддане в динаміки
player = None
plock = threading.Lock()
mute = False          # перебили: решту цієї відповіді не граємо
generating = False    # модель ще шле відповідь
busy = 0              # скільки інструментів зараз у роботі
cancelled = set()     # виклики, які людина перебила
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
      aec.args = { webrtc.noise_suppression = true webrtc.gain_control = true webrtc.high_pass_filter = true }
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
    while alive:
        try: d = playing.get(timeout=0.1)
        except queue.Empty:
            if state == "speak" and time.time() > until: mood("listen")
            continue
        with plock:
            if mute: continue
            if not player or player.poll() is not None:
                player = subprocess.Popen(["pw-play", "-P", NAME, *(["--target", "driftline_aec_sink"] if aec else []), "--raw", "--rate", "24000", "--channels", "1", "--format", "s16", "--latency", "60ms", "-"], stdin=subprocess.PIPE, stderr=subprocess.DEVNULL)
            until = max(time.time(), until) + len(d) / 48000
            p = player
        try: p.stdin.write(d); p.stdin.flush()
        except (OSError, ValueError): pass

def loudness(b):
    s = array.array("h", b)
    return (sum(x * x for x in s) / len(s)) ** 0.5 if s else 0.0

def send_audio(b): sock.send({"realtimeInput": {"audio": {"data": base64.b64encode(b).decode(), "mimeType": "audio/pcm;rate=16000"}}})

def mic(rec):
    """Шле мікрофон. Поки модель говорить, її голос із динаміків не пускаємо назад: перебити можна, лише помітно гучніше."""
    global mute, last
    echo, run, kept, n, heard = 0.0, 0, [], 0, 0
    opened = 0.0     # доки голос іде в модель, хоч вона ще зайнята
    try:
        while alive:
            b = rec.stdout.read(STEP * 2)
            if len(b) < STEP * 2: break
            v = loudness(b); n += 1
            if n % 2 == 0: say(level=round(min(1.0, v / 6000), 2))
            talking = time.time() < until + 0.25
            # поки говорить або щось робить, пропускаємо лише виразний голос: шум і чужа розмова не мають його збивати
            if (talking or busy) and time.time() >= opened:
                kept = (kept + [b])[-10:]; heard += 1
                # перші пів секунди лише міряємо, як гучно динаміки чути в мікрофоні
                if talking and heard <= 12: echo = max(echo, v)
                elif v > (max(450, echo * 1.6) if aec else max(900, echo * 1.7)): run += 1
                else: run = max(0, run - 1); echo = max(v, echo * 0.98) if talking else echo
                if run >= (3 if aec else 4):
                    if talking: mute = generating; silence_player(); say(cut=True); mood("listen")
                    opened = time.time() + 1.5
                    for x in kept: send_audio(x)
                    kept, run, last = [], 0, time.time()
                else: send_audio(bytes(len(b)))
                continue
            echo, run, kept, heard = 0.0, 0, [], 0
            if time.time() < opened and v > 500: opened = time.time() + 1.5
            send_audio(b)
    except (OSError, ws.Closed): pass

def hands_on(hands):
    """Інструменти по черзі, в окремій нитці: поки людина думає над дозволом, зв'язок живе."""
    global busy, last
    while alive:
        c = work.get()
        name, args, cid = c.get("name"), c.get("args") or {}, c.get("id")
        if cid in cancelled:
            busy -= 1
            if not busy: mood("listen")
            continue
        if name == "end_conversation": say(idle=True); stop()
        hands.dropped = lambda: cid in cancelled
        say(step=name, path=str(args.get("command") or args.get("path") or args.get("text") or args.get("name") or "")[:200])
        text, bad, did = aifiles.run(hands, name, args)
        if did: say(did=did)
        r = {"id": cid, "name": name, "response": {"error" if bad else "result": str(text)}}
        if hasattr(text, "data"): r["parts"] = [{"inlineData": {"mimeType": "image/jpeg", "data": text.data}}]   # інакше знімка модель не бачить
        # на перебитий виклик відповіді вже не чекають
        if cid not in cancelled:
            try: sock.send({"toolResponse": {"functionResponses": [r]}})
            except (OSError, ws.Closed): return
        busy -= 1; last = time.time()
        if not busy: mood("wait")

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
    silence_player()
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

END = {"name": "end_conversation", "behavior": "BLOCKING", "description": "Stop listening and end this voice conversation. Use it when the user tells you to switch off, be quiet, go away or says bye (вирубись, вимкнись, відключись, замовкни назовсім, бувай)."}

def setup(model, system, turns, lang="uk"):
    # з підказкою мови слова розпізнаються помітно точніше (на перевірці 92% проти 80%)
    hint = {"languageCodes": [{"uk": "uk-UA", "de": "de-DE", "es": "es-ES", "pl": "pl-PL", "en": "en-US"}[lang]]} if lang in ("uk", "de", "es", "pl", "en") else {}
    s = {"model": "models/" + model,
         "generationConfig": {"responseModalities": ["AUDIO"], "mediaResolution": "MEDIA_RESOLUTION_HIGH", "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": "Kore"}}}},
         "systemInstruction": {"parts": [{"text": system}]},
         "realtimeInputConfig": {"automaticActivityDetection": {"prefixPaddingMs": 200, "silenceDurationMs": 350}},
         "inputAudioTranscription": hint, "outputAudioTranscription": {},
         "contextWindowCompression": {"slidingWindow": {}},
         "tools": [{"functionDeclarations": [declare(t) for t in aifiles.tools(1000)] + [END]}]}
    if turns: s["historyConfig"] = {"initialHistoryInClientContent": True}
    return {"setup": s}

def declare(t):
    d = {"name": t[0], "description": t[1], "behavior": "BLOCKING"}
    if t[2]: d["parameters"] = {"type": "object", "properties": t[2], "required": t[3]}
    return d

def connect(key, system, turns, lang):
    why = None
    for model in MODELS:
        try:
            s = ws.WS(URL + key)
            s.send(setup(model, system, turns, lang))
            s.s.settimeout(12)
            while "setupComplete" not in s.recv(): pass
            s.s.settimeout(None)
            if turns: s.send({"clientContent": {"turns": turns, "turnComplete": True}})
            return s
        except ws.Closed as e: why = e
    raise why

def main():
    global sock, rec, mute, busy, last, generating, aec
    q = json.loads(sys.stdin.readline())
    key = ai.keys().get("gemini", "")
    if not key: return say(error="key")
    signal.signal(signal.SIGTERM, stop); signal.signal(signal.SIGINT, stop); signal.signal(signal.SIGUSR1, shut_up)
    root = aifiles.folder(q["dir"]) if q.get("dir") else None
    if q.get("dir") and not root: return say(error="nodir")
    lang = {"uk": "Ukrainian", "de": "German", "es": "Spanish", "pl": "Polish"}.get(q.get("lang"), "English")
    system = (ai.SYSTEM + ai.HANDS % ("The working folder is %s, chosen by the user." % json.dumps(os.path.basename(root), ensure_ascii=False) if root else "The working folder is the home folder of the user.")
              + f" This is a live voice conversation. Speak {lang} unless the user clearly speaks or asks for another language. Answer at once, in one to three short spoken sentences, like a friend: no lists, markdown or code. "
              "The user may mix in English or Russian words and names of programs (Telegram, Discord, Steam, Spotify, Driftline, Hyprland). If you are not sure what was said, ask briefly instead of guessing, above all before acting. "
              "When the user tells you to switch off, call end_conversation. "
              "If they interrupt with a new request, drop the old one and do the new one at once. Never work in silence: in the same turn as a tool call first say aloud what you are doing in two to five words, different each time, for example «Зараз, пишу Олександру», and call the tool at once. In a long task say a few words at each new step. Never say it is done before the tool has answered. "
              "To open a chat or write to someone call open_chat. To find something else on the screen, click it right away after one look. "
              "Before sending a message to someone, check on the screen that the right chat is open. It is now " + time.strftime("%A, %d %B %Y, %H:%M") + ".")
    hands = aifiles.Hands(root, q.get("may"), ai.ask, ai.shoot, ai.point); hands.grid, hands.seek = 1000, ai.finder(key)
    try: sock = connect(key, system, history(q.get("talk") or []), q.get("lang"))
    except ws.Closed as e: return say(error="server", text=e.why[:200])
    except OSError: return say(error="net")
    aec = echo_cancel()
    rec = subprocess.Popen(["pw-record", "-P", NAME, *(["--target", "driftline_aec_source"] if aec else []), "--rate", "16000", "--channels", "1", "--format", "s16", "--latency", "40ms", "--raw", "-"], stdout=subprocess.PIPE)
    say(ready=True); mood("listen"); last = time.time()
    for f, a in ((speaker, ()), (mic, (rec,)), (hands_on, (hands,)), (watch, ())): threading.Thread(target=f, args=a, daemon=True).start()
    try:
        while alive:
            r = sock.recv()
            c = r.get("serverContent") or {}
            t = (c.get("inputTranscription") or {}).get("text")
            if t: say(heard=t); last = time.time()
            for p in (c.get("modelTurn") or {}).get("parts", []):
                d = (p.get("inlineData") or {}).get("data")
                if d: generating = True
                if d and not mute: mood("speak"); playing.put(base64.b64decode(d)); last = time.time()
            t = (c.get("outputTranscription") or {}).get("text")
            if t and not mute: say(t=t)
            if c.get("interrupted"):
                silence_player(); say(cut=True); mood("listen"); mute = True
            if c.get("turnComplete"):
                mute = generating = False; say(turn="end")
                if not busy: hands.fresh = False      # наступне прохання: хай спершу гляне на екран
                if time.time() > until and not busy: mood("listen")
            if "toolCall" in r:
                for f in r["toolCall"].get("functionCalls", []): busy += 1; work.put(f)
                mood("work")
            if "toolCallCancellation" in r:
                cancelled.update(r["toolCallCancellation"].get("ids") or [])
                aifiles.halt()
                say(cancel=True); mood("listen")
            if "goAway" in r: break
    except ws.Closed as e:
        if alive: say(error="lost" if e.code in (1000, 1006, 1008) else "server", text=e.why[:200])
    except (OSError, ValueError):
        if alive: say(error="lost")
    stop()

if __name__ == "__main__":
    try: main()
    except Exception as e: say(error="bad", text=type(e).__name__)
