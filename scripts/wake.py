#!/usr/bin/env python3
"""Чекає, доки його покличуть на ім'я («Дріфті»). Усе на цьому ПК: звук нікуди не йде й не зберігається, слова не пишуться в журнал.
wake.py МОВА. Чи це голос, каже silero, а слова розбирає whisper, і лише початок фрази.
stdout рядками JSON: ready, name (почув ім'я: далі чекаємо, чи буде прохання), go (решта фрази: «Дріфті, включи музику» →
«включи музику»), error. Після go мовчить, доки не дозволять слухати знову. stdin: «1» слухай, «0» не слухай."""
import sys
sys.dont_write_bytecode = True
import json, os, re, subprocess, threading
import ear, listen

STEP, RATE = listen.STEP, listen.RATE
sec = lambda s: int(s * RATE / STEP)
BEAT, HEAD, PAUSE, ASK, MOST = sec(0.2), sec(1.9), sec(0.6), sec(1.4), sec(15)      # BEAT: мить після слова; ASK: скільки чекати на прохання
# підказка вчить whisper писати ім'я правильно: без неї виходить «дрівці» чи «дрести»
HINT = {"uk": "Дріфті, привіт.", "ru": "Дрифти, привет."}
NAME = re.compile(r"\b(?:г[еаио]й|геть|ей|хей|ок|окей|hey|ok|okay)?[\s,]*(?:др[іиїы][фв]т[іиїы]|дрефт[іи]|drift(?:y|i|ie|ee))\b[\s,.!?:;–—-]*", re.I)


WORD = "дріфті"
NEAR = re.compile(r"др[іиїы]ф(?:т[іи]в|т[еє]|с?ьк[іи]|с[ьт]?к?[іи]|к[іи])")
NOT = {"двісті", "тристи", "триста", "десяті", "дрібні", "десяти"}


def alike(w, most=2):
    """Чи схоже слово на ім'я: «діфті», «дрішти», «тріфті» це той самий «Дріфті», розчутий неточно."""
    if w in NOT or not re.fullmatch(r"[дт]\w{1,3}[фвсш]т[іиїые]", w): return False
    row = range(len(WORD) + 1)
    for i, a in enumerate(w, 1):
        new = [i]
        for k, b in enumerate(WORD, 1): new.append(min(row[k] + 1, new[-1] + 1, row[k - 1] + (a != b)))
        row = new
    return row[-1] <= most


def after(text, anywhere=False, loose=False):
    """Решта фрази після імені або None. Ім'я має бути на початку: «я люблю дрифти» нікого не кличе."""
    text = re.sub(r"\[[^\]]*\]|\([^)]*\)", " ", text).strip()
    m = NAME.search(text)
    if m and (anywhere or len(re.findall(r"\w+", text[:m.start()])) < 2):
        # whisper інколи повторює ту саму фразу кілька разів: досить першої
        return NAME.split(text[m.end():])[0].strip()
    # перше слово після тиші приймаємо й неточно розчуте
    w = re.findall(r"\w+", text.lower())
    if loose and w and (NEAR.fullmatch(w[0]) or alike(w[0], 1)): return re.sub(r"^\W*\w+[\s,.!?:;–—-]*", "", text) if len(set(w)) > 1 else ""
    return "" if loose and w and alike(w[0]) and set(w) == {w[0]} else None


def sure(text): return not re.search(r"др[іиїы]фт(?:\b|лайн)|drift(?:\b|\s?line)", text, re.I)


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
    near = ear.Ear()      # кличуть і з другого кінця кімнати
    may = [True]      # чи зараз наша черга слухати
    def orders():
        for l in sys.stdin: may[0] = l.strip() == "1"
        os._exit(0)      # панелі вже немає
    threading.Thread(target=orders, daemon=True).start()
    rec = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "pw-record", "-P", live.NAME, "--rate", str(RATE), "--channels", "1", "--format", "s16", "--latency", "64ms", "--raw", "-"], stdout=subprocess.PIPE)
    say(ready=True)
    # on: іде фраза; known: у ній є ім'я; over: кличуть поверх музики чи балачки, back: її гучність; calm: до фрази було тихо
    got, on, known, over, skip, calm = [], False, False, False, False, False
    run = quiet = loud = tried = due = cut = 0; back, rest = 0.0, ""
    while True:
        b = rec.stdout.read(STEP * 2)
        if len(b) < STEP * 2: return
        if not may[0]: got, on, known, skip, run, quiet = [], False, False, False, 0, 0; continue
        v = listen.rms(b); b = near(b); got.append(b)
        is_ = v > 25 and voice(b)      # у тиші мережу не будимо
        if on and over: is_ = is_ and v > back * 1.7      # поверх музики фраза кінчається, щойно стихло до тла
        loud = loud + 1 if is_ and v > max(near.loud(), back * 1.7) else max(0, loud - 1)
        if loud < 3 and not known: back = back * 0.97 + v * 0.03
        was, quiet = quiet, 0 if is_ else quiet + 1
        run = run + 1 if is_ else max(0, run - 1)
        if skip or not on:
            got = got[-16:]
            if not on and is_ and was > 25: calm = True
            elif not on and quiet > 25: calm = False
            if skip:
                # про цю фразу вже знаємо, що вона не нам. Чекаємо паузу або голос, помітно гучніший за тло
                if quiet >= PAUSE // 2: skip = on = False
                elif loud >= 4: skip, on, over, loud, tried, calm, due = False, True, True, 0, 0, False, HEAD + 16
            elif run >= 3: on, over, tried, due = True, False, 0, HEAD + 16
            continue
        if known:
            # ім'я вже є. Мовчить: чекаємо, чи попросить; говорить: дослуховуємо
            if is_: cut += 1
            if quiet < (PAUSE if cut >= 4 or rest else ASK) and len(got) < MOST: continue
            if cut >= 4: rest = after(words(b"".join(got), hint), True) or rest
            may[0] = False
            say(go=rest if len(re.findall(r"\w", rest)) > 2 else "")
            got, on, known, calm, run, rest = [], False, False, False, 0, ""
            continue
        # фраза ще не перевірена, а поверх неї озвався хтось гучніший: дослуховуємо і його
        if not over and loud >= 4 and len(got) > 30 and not calm: over, due = True, len(got) + HEAD
        end = quiet >= PAUSE or len(got) >= MOST
        # перевіряємо якнайраніше: щойно після слова мить тиші, тоді ще раз посеред фрази, і востаннє, коли вона скінчилась
        early = (quiet == BEAT or len(got) == 48) and tried < (2 if calm else 1 if over else 0) and len(got) < due
        if not (early or end or len(got) == due): continue
        tried += 1; sound = b"".join(got); text = words(sound, hint); rest = after(text, over, calm)
        # саме ім'я посеред балачки: підказка могла домалювати його зі схожого («дрифт»), тож слухаємо ще раз без неї
        if rest is not None and len(rest) < 3 and not calm and not sure(words(sound, "")): rest = None
        if rest is not None: known, cut = True, 0; say(name=True)
        elif end: got, on, run, calm = [], False, 0, False
        elif not early: got, skip, run, calm = [], True, 0, False


if __name__ == "__main__":
    # onnxruntime стоїть лише в оточенні piper
    if os.access(listen.PY, os.X_OK) and os.path.exists(listen.MODEL) and sys.prefix != os.path.join(listen.HOME, "venv"):
        os.execv(listen.PY, [listen.PY, "-W", "ignore", os.path.abspath(__file__)] + sys.argv[1:])
    try: main(sys.argv[1] if len(sys.argv) > 1 else "uk")
    except (KeyboardInterrupt, BrokenPipeError): pass
