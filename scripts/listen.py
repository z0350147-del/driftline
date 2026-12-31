#!/usr/bin/env python3
"""Слухає мікрофон, доки людина говорить. Пише wav і виходить після паузи.
Код 0: є що розпізнати; 2: нічого не сказали. SIGINT: досить, бери що є.

Мову від шуму відрізняє маленька мережа silero (лежить поруч із piper). Без неї лишається гучність."""
import array, os, signal, subprocess, sys, wave

HOME = os.path.expanduser("~/.local/share/piper")
MODEL, PY = os.path.join(HOME, "silero_vad.onnx"), os.path.join(HOME, "venv/bin/python3")
RATE, STEP = 16000, 512                                 # 32 мс: стільки хоче silero
PAUSE, WAIT, MOST = (int(s * RATE / STEP) for s in (0.9, 12, 60))

def neural():
    """Функція «це голос?» на silero або None."""
    try:
        import numpy as np, onnxruntime as ort
        net = ort.InferenceSession(MODEL, providers=["CPUExecutionProvider"])
    except Exception:
        return None
    state, ctx, on = np.zeros((2, 1, 128), np.float32), np.zeros(64, np.float32), [False]
    def voice(b):
        nonlocal state, ctx
        a = np.frombuffer(b, np.int16).astype(np.float32) / 32768
        p, state = net.run(None, {"input": np.concatenate([ctx, a])[None, :], "state": state, "sr": np.array(RATE, np.int64)})
        ctx = a[-64:]
        # почати важче, ніж продовжити: тихі кінці слів не рвуть фразу
        on[0] = p[0][0] > (0.35 if on[0] else 0.6)
        return on[0]
    return voice

def volume():
    floor, peak = None, 0.0
    def voice(b):
        nonlocal floor, peak
        s = array.array("h", b)
        v = (sum(x * x for x in s) / len(s)) ** 0.5
        floor = v if floor is None else min(floor * 1.01 + 1, v)
        peak = max(v, peak * 0.995)
        # тиша це не лише «як шум кімнати», а й набагато тихіше за щойно сказане
        return v > max(350, min(floor * 3, 2500), peak * 0.18)
    return voice

def main(out):
    voice = neural() or volume()
    rec = subprocess.Popen(["pw-record", "-P", "{ application.name = Driftline }", "--rate", str(RATE), "--channels", "1", "--format", "s16", "--raw", "-"], stdout=subprocess.PIPE)
    stop = []
    signal.signal(signal.SIGINT, lambda *a: (stop.append(1), rec.terminate()))
    signal.signal(signal.SIGTERM, lambda *a: (rec.terminate(), sys.exit(2)))
    got, spoke, quiet, run = [], False, 0, 0
    for n in range(MOST):
        b = rec.stdout.read(STEP * 2)
        if len(b) < STEP * 2: break
        got.append(b)
        on = voice(b)
        run = run + 1 if on else 0; quiet = 0 if on else quiet + 1
        if run >= 6: spoke = True
        if not spoke:
            got = got[-25:]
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
    # onnxruntime стоїть лише в оточенні piper
    if os.access(PY, os.X_OK) and os.path.exists(MODEL) and sys.prefix != os.path.join(HOME, "venv"):
        os.execv(PY, [PY, __file__] + sys.argv[1:])
    sys.exit(main(sys.argv[1]))
