#!/usr/bin/env python3
"""Чекає, доки його покличуть на ім'я («Дріфті»). Усе на цьому ПК: звук нікуди не йде й не зберігається, слова не пишуться в журнал.
wake.py МОВА. Чи це голос, каже silero, а слова розбирає whisper, і лише початок фрази.
stdout рядками JSON: ready, name (почув ім'я), go (решта фрази: «Дріфті, включи музику» → «включи музику»), error."""
import sys
sys.dont_write_bytecode = True
import json, os, re, subprocess
import listen

STEP, RATE = listen.STEP, listen.RATE
sec = lambda s: int(s * RATE / STEP)
HEAD, PAUSE, MOST = sec(1.9), sec(0.6), sec(15)
# підказка вчить whisper писати ім'я правильно: без неї виходить «дрівці» чи «дрести»
HINT = {"uk": "Дріфті, привіт.", "ru": "Дрифти, привет."}
NAME = re.compile(r"\b(?:гей|ей|хей|ок|окей|hey|ok|okay)?[\s,]*(?:др[іиїы][фв]т[іиїы]|дрефт[іи]|drift(?:y|i|ie|ee))\b[\s,.!?:;–—-]*", re.I)


def after(text, anywhere=False):
    """Решта фрази після імені або None. Ім'я має бути на початку: «я люблю дрифти» нікого не кличе."""
    text = re.sub(r"\[[^\]]*\]|\([^)]*\)", " ", text).strip()
    m = NAME.search(text)
    if not m or (not anywhere and len(re.findall(r"\w+", text[:m.start()])) > 1): return None
    # whisper інколи повторює ту саму фразу кілька разів: досить першої
    return NAME.split(text[m.end():])[0].strip()


def sure(text): return bool(re.search(r"др[іиїыеєэ]|dr[iey]", text, re.I)) and not re.search(r"др[іиїы]фт(?:\b|лайн)|drift(?:\b|\s?line)", text, re.I)


def say(**o): print(json.dumps(o, ensure_ascii=False), flush=True)


def main(lang):
    import live, talk
    if not talk.brain(): return say(error="ears")
    def words(raw, hint):
        ctx = min(1500, max(512, int(len(raw) / 2 / RATE * 50) + 192) // 64 * 64)
        try: return talk.form("http://127.0.0.1:%d/inference" % talk.PORT, talk.whisper(raw), {}, 20, language=lang, response_format="text", audio_ctx=ctx, prompt=hint, temperature="0", temperature_inc="0")
        except (OSError, ValueError): return ""
    hint = HINT.get(lang, "Drifty, hello.")
    voice = listen.neural() or listen.volume()
    rec = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "pw-record", "-P", live.NAME, "--rate", str(RATE), "--channels", "1", "--format", "s16", "--latency", "128ms", "--raw", "-"], stdout=subprocess.PIPE)
    say(ready=True)
    # on: іде фраза; known: у ній є ім'я; back: гучність тла (музика, фільм), поверх якого теж можуть покликати
    got, on, known, over, run, quiet, back, loud = [], False, False, False, 0, 0, 0.0, 0
    skip, due = False, 0      # due: на якому кадрі перевіряємо початок фрази
    while True:
        b = rec.stdout.read(STEP * 2)
        if len(b) < STEP * 2: return
        v = listen.rms(b); got.append(b)
        is_ = v > 60 and voice(b)      # у тиші мережу не будимо
        if on and over: is_ = is_ and v > back * 1.7      # поверх музики фраза кінчається, щойно стихло до тла
        loud = loud + 1 if is_ and v > max(300, back * 1.7) else max(0, loud - 1)
        if loud < 3 and not known: back = back * 0.97 + v * 0.03
        run = run + 1 if is_ else max(0, run - 1); quiet = 0 if is_ else quiet + 1
        if skip or not on:
            got = got[-16:]
            if skip:
                # про цю фразу вже знаємо, що вона не нам. Чекаємо паузу або голос, помітно гучніший за тло
                if quiet >= PAUSE // 2: skip = on = False
                elif loud >= 4: skip, on, over, loud, due = False, True, True, 0, HEAD + 16
            elif run >= 4: on, over, due = True, False, HEAD + 16
            continue
        # фраза ще не перевірена, а поверх неї озвався хтось гучніший: дослуховуємо і його
        if not known and not over and loud >= 4 and len(got) > 30: over, due = True, len(got) + HEAD
        end = quiet >= PAUSE or len(got) >= MOST
        if not known and (end or len(got) == due):
            text = words(b"".join(got), hint); rest = after(text, over)
            # саме ім'я без прохання: підказка могла домалювати його зі схожого («дрифт»), тож слухаємо ще раз без неї
            if rest is not None and len(rest) < 3 and not sure(words(b"".join(got), "")): rest = None
            if rest is None:
                got, skip, on, run = [], not end, not end, 0; continue
            known = True
            if not end: say(name=True)
        if known and end:
            if len(got) > due: rest = after(words(b"".join(got), hint), True) or ""
            return say(go=rest if len(re.findall(r"\w", rest)) > 2 else "")
        if end: got, on, run = [], False, 0


if __name__ == "__main__":
    # onnxruntime стоїть лише в оточенні piper
    if os.access(listen.PY, os.X_OK) and os.path.exists(listen.MODEL) and sys.prefix != os.path.join(listen.HOME, "venv"):
        os.execv(listen.PY, [listen.PY, "-W", "ignore", os.path.abspath(__file__)] + sys.argv[1:])
    try: main(sys.argv[1] if len(sys.argv) > 1 else "uk")
    except (KeyboardInterrupt, BrokenPipeError): pass
