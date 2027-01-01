#!/usr/bin/env python3
"""Читає уголос текст зі stdin. Відповідь Gemini чи OpenAI читає їхній же голос (ключ той самий, нікуди нового
текст не йде), решту читає piper на цьому ПК. «--check»: чи є чим говорити.
«--try gemini|openai|here голос мова»: дати послухати голос. Код 3: немає ключа, 4: немає голосів на ПК."""
import base64, json, os, re, signal, subprocess, sys, urllib.request, wave
sys.dont_write_bytecode = True
import swift

HOME = os.path.expanduser("~/.local/share/piper")
PIPER = os.path.join(HOME, "venv/bin/piper")
HERE = {"lada": "0", "mykyta": "1", "tetiana": "2"}
GEMINI = ("Kore", "Aoede", "Leda", "Zephyr", "Puck", "Charon", "Fenrir", "Orus")
OPENAI = ("coral", "nova", "shimmer", "sage", "ash", "echo", "onyx", "verse")

def chosen(what, known):
    """Голос, вибраний у налаштуваннях."""
    try: v = json.load(open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "settings.json"))).get(what)
    except (OSError, ValueError, AttributeError): v = None
    return v if isinstance(v, str) and v in known else None

VOICES = {"uk": ("uk_UA-ukrainian_tts-medium", ["-s", HERE[chosen("aiToneHere", HERE) or "tetiana"]]), "en": ("en_US-lessac-medium", [])}
HELLO = {"uk": "Привіт! Це мій голос.", "de": "Hallo! Das ist meine Stimme.", "es": "¡Hola! Esta es mi voz.", "pl": "Cześć! To mój głos.", "ru": "Привет! Это мой голос.", "en": "Hi! This is my voice."}

def voice(lang):
    name, extra = VOICES[lang]
    path = os.path.join(HOME, "voices", name + ".onnx")
    return (path, extra) if os.path.exists(path) else None

def plain(t):
    """Те, що варто вимовляти: без коду, посилань і значків розмітки."""
    t = re.sub(r"```.*?(```|$)", " ", t, flags=re.S)
    t = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", t)
    t = re.sub(r"https?://\S+|<[^>]*>", " ", t)
    t = re.sub(r"^\s*(#+|[-*+]|\d+\.|>)\s+", "", t, flags=re.M)
    t = re.sub(r"[`*_~|#\U0001F000-\U0001FAFF\u2600-\u27BF]", "", t)
    t = re.sub(r"\s+", " ", t).strip()
    if len(t) > 900:
        cut = max(t.rfind(c, 0, 900) for c in ".!?")
        t = t[:cut + 1] if cut > 200 else t[:900]
    return t

def key(who="gemini"):
    try: return json.load(open(os.path.expanduser("~/.local/state/driftline/ai-keys.json"))).get(who, "")
    except (OSError, ValueError): return ""

def player(rate, **kw):
    return subprocess.Popen(["pw-play", "--raw", "--rate", str(rate), "--channels", "1", "--format", "s16", "-"], **kw)

def sound(bits, save=None):
    """Грає шматки з першого ж. False, якщо не зазвучало. save: лишити запис, щоб удруге не питати мережу."""
    play, all_ = None, []
    try:
        for b in bits:
            if not play: play = player(24000, stdin=subprocess.PIPE); print("on", flush=True)     # вікно показує хвильку лише від цієї миті
            play.stdin.write(b); play.stdin.flush()
            if save: all_.append(b)
    except (OSError, ValueError, KeyError): all_ = []
    if not play: return False
    try: play.stdin.close()
    except OSError: pass
    play.wait()
    if all_:
        os.makedirs(os.path.dirname(save), exist_ok=True)
        with wave.open(save + ".part", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(24000); w.writeframes(b"".join(all_))
        os.replace(save + ".part", save)
    return True

def openai(text, k, name=None):
    import ai
    with ai.call("openai", "/audio/speech", k, {"model": "gpt-4o-mini-tts", "voice": name or chosen("aiToneOpen", OPENAI) or "coral", "input": text, "response_format": "pcm"}, 20) as r:
        while True:
            b = r.read(9600)
            if not b: return
            if len(b) % 2: b += r.read(1)
            yield b

def gemini(text, k, name=None):
    base = os.environ.get("DRIFTLINE_AI_BASE") or "https://generativelanguage.googleapis.com"
    body = {"contents": [{"parts": [{"text": text}]}], "generationConfig": {"responseModalities": ["AUDIO"],
            "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": name or chosen("aiTone", GEMINI) or "Kore"}}}}}
    req = urllib.request.Request(base + "/v1beta/models/gemini-3.8-flash-lite-tts:streamGenerateContent?alt=sse",
                                 json.dumps(body).encode(), {"x-goog-api-key": k, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=20) as r:
        for line in r:
            if not line.startswith(b"data:"): continue
            for c in json.loads(line[5:]).get("candidates", []):
                for p in c.get("content", {}).get("parts", []):
                    if "inlineData" in p: yield base64.b64decode(p["inlineData"]["data"])

def live(text, k, name):
    """Той самий голос через Gemini Live: озивається за секунду, тоді як звичайне озвучення готує фразу до десяти."""
    import live as L, ws
    for model in L.MODELS:
        try:
            s = ws.WS(L.URL + k)
            s.s.settimeout(6)
            s.send({"setup": {"model": "models/" + model, "generationConfig": {"responseModalities": ["AUDIO"], "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": name}}}},
                    "systemInstruction": {"parts": [{"text": "You are a voice sample. Say exactly the text you are given, warmly, in its language, and nothing else."}]}}})
            while "setupComplete" not in s.recv(): pass
            s.send({"clientContent": {"turns": [{"role": "user", "parts": [{"text": text}]}], "turnComplete": True}})
            while True:
                c = s.recv().get("serverContent") or {}
                for p in (c.get("modelTurn") or {}).get("parts", []):
                    if "inlineData" in p: yield base64.b64decode(p["inlineData"]["data"])
                if c.get("turnComplete"): return
        except ws.Closed: continue

def first(*ways):
    """Перший спосіб, який дав звук."""
    for w in ways:
        some = False
        try:
            for b in w(): some = True; yield b
        except Exception:
            if some: return
        if some: return

def alone():
    """Нас зупинили: разом із нами замовкають і ті, кого ми запустили."""
    os.setpgrp()
    def quit(*a):
        signal.signal(signal.SIGTERM, signal.SIG_IGN); os.killpg(0, signal.SIGTERM); os._exit(0)
    signal.signal(signal.SIGTERM, quit)

def local(text, path, extra):
    make = subprocess.Popen([PIPER, "-m", path, *extra, "--output-raw"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    play = player(json.load(open(path + ".json"))["audio"]["sample_rate"], stdin=make.stdout); print("on", flush=True)
    make.stdout.close()
    # український голос не знає великих літер
    make.stdin.write((text.lower() + "\n").encode()); make.stdin.close()
    return play.wait()

def sample(kind, name, lang):
    alone()
    if kind == "here":
        v = voice("uk")
        if name not in HERE or not v or not os.access(PIPER, os.X_OK): return 4
        return local(HELLO["uk"], v[0], ["-s", HERE[name]])
    if name not in (GEMINI if kind == "gemini" else OPENAI): return 1
    lang = lang if lang in HELLO else "en"
    save = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "driftline/voices", f"{kind}-{name}-{lang}-2.wav")
    if os.path.exists(save): print("on", flush=True); return subprocess.call(["pw-play", save])
    k = key(kind)
    if not k: return 3
    t = HELLO[lang]
    return 0 if sound(first(lambda: live(t, k, name), lambda: gemini(t, k, name)) if kind == "gemini" else openai(t, k, name), save) else 1

def main():
    if sys.argv[1:2] == ["--try"]: return sample(*(sys.argv[2:5] + ["", "", ""])[:3])
    here = os.access(PIPER, os.X_OK) and bool(voice("uk") or voice("en"))
    who = {"gemini": gemini, "openai": openai}.get(sys.argv[-1])
    k = key(sys.argv[-1]) if who else ""
    if not here and not k: return 1
    if "--check" in sys.argv: return 0
    text = plain(json.loads(sys.stdin.readline()))
    if not text: return 0
    alone()
    # не вийшло (немає мережі, вичерпано ліміт): читає piper
    if k and sound(who(text, k)): return 0
    if not here: return 1
    lang = "uk" if re.search("[а-яіїєґ]", text, re.I) else "en"
    path, extra = voice(lang) or voice("en") or voice("uk")
    return local(text, path, extra)

if __name__ == "__main__":
    sys.exit(main())
