#!/usr/bin/env python3
"""Диктування в нотатки. Модель лежить у пам'яті, поки ввімкнено мікрофон, тому фраза готова за пів секунди.
stdin: рядки {"wav", "by", "lang", "sure"}; відповідь на кожен: {"t": слова} або {"none": true}.
Коли в чаті вибрано Gemini, слухають обоє: він точніший, але чекаємо його недовго."""
import json, os, queue, signal, socket, subprocess, sys, threading, time, urllib.request, wave
sys.dont_write_bytecode = True
import hear

MODEL = os.path.expanduser("~/.local/share/whisper/model.bin")
GRACE, MOST = 2.5, 12        # скільки чекати Gemini, коли свій текст уже є; і взагалі
web = urllib.request.build_opener(urllib.request.ProxyHandler({}))
CODES = {"ukrainian": "uk", "english": "en", "german": "de", "spanish": "es", "polish": "pl", "russian": "ru"}


class Here:
    """Whisper на цьому ПК."""
    def __init__(self):
        self.p = None; self.port = 0
        if not os.path.exists(MODEL): return
        with socket.socket() as f: f.bind(("127.0.0.1", 0)); self.port = f.getsockname()[1]
        try: self.p = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "whisper-server", "-m", MODEL, "--host", "127.0.0.1", "--port", str(self.port), "-nt"],
                                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except OSError: self.p = None

    def ask(self, wav, lang, ctx):
        mark = "driftline" + os.urandom(8).hex(); body = b""
        for k, v in {"language": lang, "response_format": "verbose_json", "audio_ctx": ctx}.items():
            body += f'--{mark}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
        body += f'--{mark}\r\nContent-Disposition: form-data; name="file"; filename="a.wav"\r\nContent-Type: audio/wav\r\n\r\n'.encode() + wav + f"\r\n--{mark}--\r\n".encode()
        q = urllib.request.Request("http://127.0.0.1:%d/inference" % self.port, body, {"Content-Type": "multipart/form-data; boundary=" + mark})
        for _ in range(150):        # модель ще завантажується
            try:
                with web.open(q, timeout=40) as r: d = json.load(r)
                return d.get("text", "").strip(), CODES.get(str(d.get("detected_language") or d.get("language")).lower(), "")
            except urllib.error.URLError:
                if self.p.poll() is not None: break
                time.sleep(0.1)
        raise OSError("whisper")

    def words(self, path, lang, sure):
        if not self.p or self.p.poll() is not None: raise OSError("whisper")
        with open(path, "rb") as f: wav = f.read()
        with wave.open(path) as w: sec = w.getnframes() / w.getframerate()
        ctx = 0 if sec > 24 else min(1500, max(512, int(sec * 50) + 192) // 64 * 64)     # вікно за довжиною фрази: коротке втричі швидше
        if sure: return self.ask(wav, lang, ctx)[0]
        t, was = self.ask(wav, "auto", ctx)
        # коротку фразу легко сплутати з чужою мовою: вірмо лише рідній та англійській
        return t if was in (lang, "en") else self.ask(wav, lang, ctx)[0]


def cloud(q):
    return hear.words({"wav": q["wav"], "lang": q["lang"], "talk": []})


def one(here, q):
    got, box = {}, queue.Queue()
    def go(name, f):
        try: box.put((name, f()))
        except Exception: box.put((name, None))
    left = {"here"} | ({"cloud"} if q.get("by") == "gemini" else set())
    threading.Thread(target=go, args=("here", lambda: here.words(q["wav"], q["lang"], q.get("sure"))), daemon=True).start()
    if "cloud" in left: threading.Thread(target=go, args=("cloud", lambda: cloud(q)), daemon=True).start()
    end = time.time() + MOST + (30 if "cloud" not in left else 0)
    soft = time.time() + GRACE
    while left:
        wait = (soft if got.get("here") else end) - time.time()
        if wait <= 0: break
        try: name, t = box.get(timeout=wait)
        except queue.Empty: break
        left.discard(name); got[name] = t
        if name == "cloud" and t is not None: return {"t": t}
    return {"t": got["here"]} if got.get("here") is not None else {"none": True}


def main():
    signal.signal(signal.SIGTERM, lambda *a: os._exit(0))
    here = Here()
    for line in sys.stdin:
        try: q = json.loads(line)
        except ValueError: continue
        print(json.dumps(one(here, q), ensure_ascii=False), flush=True)
        try: os.remove(q["wav"])
        except OSError: pass


if __name__ == "__main__":
    main()
