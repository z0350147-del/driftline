#!/usr/bin/env python3
"""Читає уголос текст зі stdin голосом piper. «--check»: чи є чим говорити."""
import json, os, re, signal, subprocess, sys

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

def main():
    if not os.access(PIPER, os.X_OK) or not (voice("uk") or voice("en")): return 1
    if "--check" in sys.argv: return 0
    text = plain(json.loads(sys.stdin.readline()))
    if not text: return 0
    lang = "uk" if re.search("[а-яіїєґ]", text, re.I) else "en"
    path, extra = voice(lang) or voice("en") or voice("uk")
    os.setpgrp()
    def quit(*a):
        signal.signal(signal.SIGTERM, signal.SIG_IGN); os.killpg(0, signal.SIGTERM); os._exit(0)
    signal.signal(signal.SIGTERM, quit)
    make = subprocess.Popen([PIPER, "-m", path, *extra, "--output-raw"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    rate = json.load(open(path + ".json"))["audio"]["sample_rate"]
    play = subprocess.Popen(["pw-play", "--raw", "--rate", str(rate), "--channels", "1", "--format", "s16", "-"], stdin=make.stdout)
    make.stdout.close()
    # український голос не знає великих літер
    make.stdin.write((text.lower() + "\n").encode()); make.stdin.close()
    return play.wait()

if __name__ == "__main__":
    sys.exit(main())
