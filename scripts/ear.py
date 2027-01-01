"""Слух здалеку. Тихий голос із-за метра від мікрофона підсилює до звичайної гучності, а шум кімнати не роздуває.
Працює шматками, без сторонніх бібліотек: зріз гулу, оцінка тла, підсилення під голос, м'яка межа."""
import array, math

GOAL, MOST, HISS, TOP = 3500.0, 24.0, 600.0, 30000.0      # гучність мови, найбільше підсилення, найгучніше дозволене тло, стеля


class Ear:
    def __init__(self, rate=16000):
        self.k = math.exp(-2 * math.pi * 90 / rate)      # усе нижче 90 Гц: гул і стукіт по столу
        self.px = self.py = 0.0
        self.floor, self.low, self.n = None, None, 0      # тло: найтихіше за останні секунди
        self.voice, self.gain = 0.0, 1.0

    def loud(self): return max(120.0, (self.floor or 0) * 3.5)      # тихіше за це точно не звертання

    def __call__(self, b):
        s = array.array("h", b)
        if not s: return b
        k, x0, y0, out, total = self.k, self.px, self.py, [], 0.0
        for x in s:
            y0 = k * (y0 + x - x0); x0 = x; out.append(y0); total += y0 * y0
        self.px, self.py = x0, y0
        v = (total / len(out)) ** 0.5; sec = len(out) / 16000
        # тло: вниз одразу, вгору лише коли тихіше вже кілька секунд не було
        self.low = v if self.low is None else min(self.low, v); self.n += sec
        if self.floor is None or v < self.floor: self.floor = v
        elif self.n >= 3: self.floor += (self.low - self.floor) * 0.6; self.low, self.n = v, 0.0
        if v > max(35.0, self.floor * 2.2):      # схоже на голос
            self.voice = v if v > self.voice else self.voice + (v - self.voice) * min(1.0, sec * 1.6)
        want = min(MOST, GOAL / max(self.voice, 1.0)) if self.voice else 4.0
        want = max(1.0, min(want, HISS / max(self.floor, 1.0)))
        # гучне приглушуємо миттю, тихе підіймаємо плавно
        was = self.gain
        self.gain = want if want < was else was + (want - was) * min(1.0, sec * 5)
        step, g, res = (self.gain - was) / len(out), was, array.array("h", bytes(len(b)))
        for i, y in enumerate(out):
            g += step; y *= g
            if y > 20000 or y < -20000:      # ближче до стелі стискаємо, а не ріжемо
                a = abs(y) - 20000; y = math.copysign(20000 + (TOP - 20000) * a / (a + 10000), y)
            res[i] = int(y)
        return res.tobytes()
