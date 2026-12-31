#!/usr/bin/env python3
"""Читає уголос текст зі stdin. Відповідь Gemini читає його ж голос (ключ той самий, нікуди нового
текст не йде), решту читає piper на цьому ПК. «--check»: чи є чим говорити."""
import base64, json, os, re, signal, subprocess, sys, urllib.request

HOME = os.path.expanduser("~/.local/share/piper")
PIPER = os.path.join(HOME, "venv/bin/piper")
VOICES = {"uk": ("uk_UA-ukrainian_tts-medium", ["-s", "2"]), "en": ("en_US-lessac-medium", [])}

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

def key():
    try: return json.load(open(os.path.expanduser("~/.local/state/driftline/ai-keys.json"))).get("gemini", "")
    except (OSError, ValueError): return ""

def player(rate, **kw):
    return subprocess.Popen(["pw-play", "--raw", "--rate", str(rate), "--channels", "1", "--format", "s16", "-"], **kw)

def gemini(text, k):
    """Голос Gemini, грає з першого ж шматка. False, якщо не зазвучав."""
    base = os.environ.get("DRIFTLINE_AI_BASE") or "https://generativelanguage.googleapis.com"
    body = {"contents": [{"parts": [{"text": text}]}], "generationConfig": {"responseModalities": ["AUDIO"],
            "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": "Kore"}}}}}
    req = urllib.request.Request(base + "/v1beta/models/gemini-3.8-flash-lite-tts:streamGenerateContent?alt=sse",
                                 json.dumps(body).encode(), {"x-goog-api-key": k, "Content-Type": "application/json"})
    play = None
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            for line in r:
                if not line.startswith(b"data:"): continue
                for c in json.loads(line[5:]).get("candidates", []):
                    for p in c.get("content", {}).get("parts", []):
                        if "inlineData" not in p: continue
                        play = play or player(24000, stdin=subprocess.PIPE)
                        play.stdin.write(base64.b64decode(p["inlineData"]["data"])); play.stdin.flush()
    except (OSError, ValueError, KeyError): pass
    if not play: return False
    play.stdin.close(); play.wait()
    return True

def main():
    here = os.access(PIPER, os.X_OK) and bool(voice("uk") or voice("en"))
    k = key() if sys.argv[-1] == "gemini" else ""
    if not here and not k: return 1
    if "--check" in sys.argv: return 0
    text = plain(json.loads(sys.stdin.readline()))
    if not text: return 0
    os.setpgrp()
    def quit(*a):
        signal.signal(signal.SIGTERM, signal.SIG_IGN); os.killpg(0, signal.SIGTERM); os._exit(0)
    signal.signal(signal.SIGTERM, quit)
    # не вийшло (немає мережі, вичерпано ліміт): читає piper
    if k and gemini(text, k): return 0
    if not here: return 1
    lang = "uk" if re.search("[а-яіїєґ]", text, re.I) else "en"
    path, extra = voice(lang) or voice("en") or voice("uk")
    make = subprocess.Popen([PIPER, "-m", path, *extra, "--output-raw"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    rate = json.load(open(path + ".json"))["audio"]["sample_rate"]
    play = player(rate, stdin=make.stdout)
    make.stdout.close()
    # український голос не знає великих літер
    make.stdin.write((text.lower() + "\n").encode()); make.stdin.close()
    return play.wait()

if __name__ == "__main__":
    sys.exit(main())
