#!/usr/bin/env python3
"""Слухає мікрофон, доки людина говорить. Пише wav і виходить після паузи.
Код 0: є що розпізнати; 2: нічого не сказали. SIGINT: досить, бери що є."""
import array, signal, subprocess, sys, wave

RATE, STEP = 16000, 1600          # 0.1 с
PAUSE, WAIT, MOST = 9, 120, 600  # у кроках: пауза в кінці, чекання першого слова, найдовше

def loud(b):
    s = array.array("h", b)
    return (sum(x * x for x in s) / max(1, len(s))) ** 0.5

def main(out):
    rec = subprocess.Popen(["pw-record", "-P", "{ application.name = Driftline }", "--rate", str(RATE), "--channels", "1", "--format", "s16", "--raw", "-"], stdout=subprocess.PIPE)
    stop = []
    signal.signal(signal.SIGINT, lambda *a: (stop.append(1), rec.terminate()))
    signal.signal(signal.SIGTERM, lambda *a: (rec.terminate(), sys.exit(2)))
    got, floor, spoke, quiet, run = [], None, False, 0, 0
    for n in range(MOST):
        b = rec.stdout.read(STEP * 2)
        if not b: break
        v = loud(b[:len(b) // 2 * 2]); got.append(b)
        # шум кімнати: тихіше за все досі, повільно росте
        floor = v if floor is None else min(floor * 1.02 + 1, v) if v > floor else v
        on = v > max(350, min(floor * 3.5, 2500))
        run = run + 1 if on else 0; quiet = 0 if on else quiet + 1
        if run >= 2: spoke = True
        if not spoke:
            got = got[-8:]
            if n >= WAIT: break
        elif quiet >= PAUSE: break
        if stop: break
    rec.terminate()
    # натиснули «досить»: віддаємо записане, навіть якщо тихо говорили
    if not spoke and not stop: return 2
    with wave.open(out, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(b"".join(got))
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
