"""Рука ШІ: його власний курсор, що лишається там, де сказали, може тримати кнопку й тягти. Справжній курсор у Wayland один,
тож на час дії твій ховається й вертається на місце, а щойно ти поворухнеш мишкою, рука одразу віддає її тобі."""
import json, os, socket, struct, subprocess, threading, time
import vptr

SAFE = 30      # довше кнопку не тримаємо


HYPR = os.environ.get("DRIFT_WM", "Hyprland") == "Hyprland"
if not HYPR:
    import wm
    WM = wm.find()

def other(text):
    """Не Hyprland: те саме просимо в wm.py. Тонких налаштувань курсора там нема, тож їх просто нема кому чути."""
    if text.startswith("j/"): return json.dumps({} if text.startswith("j/getoption") else wm.answer(WM, text[2:]))
    if text.startswith("/dispatch "):
        try: wm.dispatch(WM, text[10:])
        except (wm.Cant, EOFError, KeyError, StopIteration) as e: return str(e)
    return "ok"

def hypr(text):
    """Запит до Hyprland напряму: hyprctl запускається довше, ніж триває один крок курсора."""
    if not HYPR: return other(text)
    p = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), "hypr", os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", ""), ".socket.sock")
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.settimeout(3); s.connect(p); s.sendall(text.encode()); out = b""
        while True:
            d = s.recv(65536)
            if not d: return out.decode(errors="replace")
            out += d

def ask(what):
    try: return json.loads(hypr("j/" + what)) or {}
    except (OSError, ValueError): return {}

def lua(code):
    try: return hypr("/eval " + code).strip() == "ok"
    except OSError: return False

def do(code):
    try: return hypr("/dispatch " + code).strip() == "ok"
    except OSError: return False

def option(name):
    j = ask("getoption " + name)
    return j["bool"] if "bool" in j else j.get("int")

def ease(t): return 4 * t ** 3 if t < 0.5 else 1 - (2 - 2 * t) ** 3 / 2      # та сама крива, що й у намальованого курсора


class Idle(vptr.Wayland):
    """Чи людина просто зараз щось робить мишкою або клавіатурою. Що саме, не видно: лише «ворухнулась» і «спокій»."""
    def __init__(self):
        super().__init__(); self.on, self.at, self.mine = False, 0.0, 0.0
        if "ext_idle_notifier_v1" not in self.found: raise OSError("no idle notifier")
        seat = self._bind(self.found["wl_seat"], "wl_seat"); boss = self._bind(self.found["ext_idle_notifier_v1"], "ext_idle_notifier_v1")
        self.id = self._new(); self._send(boss, 1, struct.pack("<III", self.id, 1500, seat))
        self.pause = self._new(); self._send(boss, 1, struct.pack("<III", self.pause, 250, seat)); self.rest = threading.Event()
        self.s.settimeout(None)
        threading.Thread(target=self._watch, daemon=True).start()

    def _watch(self):
        try:
            for obj, op, _ in self._events(0):
                if obj == self.pause: self.rest.set() if op == 0 else self.rest.clear()      # чверть секунди без натисків
                if obj != self.id: continue
                now = time.monotonic()
                if op == 1: self.on = now - self.mine > 0.25      # ворухнулось щойно після нашої дії: то ми самі
                elif self.on: self.on, self.at = False, now - 1.5
        except OSError: self.on = False

    def busy(self, within=5): return self.on or time.monotonic() - self.at < within


class Hand:
    def __init__(self, tell=lambda on: None):
        self.tell, self.lock = tell, threading.RLock()
        self.p = self.guard = None
        self.x = self.y = 0
        self.was, self.down, self.since, self.back = {}, set(), 0.0, ""
        self.idle = None

    def ready(self):
        """Стежимо, чи людина за роботою, від початку розмови."""
        if self.idle is None:
            try: self.idle = Idle()
            except (OSError, struct.error): self.idle = False

    def mine(self):
        if self.idle: self.idle.mine = time.monotonic()

    def user_busy(self): return bool(self.idle) and self.idle.busy()

    @property
    def held(self): return self.p is not None

    def take(self, aside=False):
        """Беремо мишку. aside: людина друкує в іншому вікні, тож клац не забирає в неї клавіатуру."""
        follow = "hl.config({ cursor = { invisible = true }, input = { follow_mouse = %d } })" % (3 if aside else 2)
        if self.p: lua(follow); return
        p = vptr.Pointer()
        # не смикаємо курсор з-під руки: чекаємо, доки людина перестане ним водити
        self.was = ask("cursorpos")
        for _ in range(40):
            time.sleep(0.05); now = ask("cursorpos")
            if now == self.was: break
            self.was = now
        self.x, self.y = self.was.get("x", self.x), self.was.get("y", self.y)
        self.back = "hl.config({ cursor = { invisible = %s }, input = { follow_mouse = %d } })" % ("true" if option("cursor:invisible") else "false", 1 if option("input:follow_mouse") is None else option("input:follow_mouse"))
        # запобіжник: хоч би що сталося з нами, курсор не лишиться невидимим
        self.guard = subprocess.Popen(["sh", "-c", 'read -r x; [ "$x" = ok ] || [ "${DRIFT_WM:-Hyprland}" != Hyprland ] || hyprctl eval "$1"', "sh", self.back], stdin=subprocess.PIPE, start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.tell(True); lua(follow); self.p = p
        threading.Thread(target=self._watch, args=(p,), daemon=True).start()

    def put(self, x, y):
        """Ставить мишку в точку. False, якщо людина вже забрала її собі."""
        with self.lock:
            if not self.p: return False
            self.x, self.y = round(x), round(y); self.mine()
            if HYPR: do("hl.dsp.cursor.move({ x = %d, y = %d })" % (self.x, self.y)); self.p.nudge()
            else: self.p.place(self.x, self.y)
            return True

    def glide(self, x, y, ms):
        """Веде мишку разом із намальованим курсором: щоб тягти, вікно має бачити весь шлях."""
        x0, y0, t0 = self.x, self.y, time.monotonic()
        while True:
            t = min(1.0, (time.monotonic() - t0) * 1000 / max(1, ms)); k = ease(t)
            with self.lock:
                if not self.p: return False
                self.put(x0 + (x - x0) * k, y0 + (y - y0) * k)
            if t >= 1: return True
            time.sleep(0.012)

    def button(self, name, on):
        with self.lock:
            if not self.p: return
            self.mine(); self.p.button(name, on)
            (self.down.add if on else self.down.discard)(name)
            if on: self.since = time.monotonic()

    def click(self, x, y, name, times=1):
        with self.lock:
            self.put(x, y); time.sleep(0.03); self.put(x, y); time.sleep(0.07)      # вікно має встигнути помітити курсор
            for i in range(times):
                if i: time.sleep(0.09)
                self.button(name, True); time.sleep(0.05); self.button(name, False)
            time.sleep(0.08)

    def scroll(self, x, y, amount):
        with self.lock:
            self.put(x, y); time.sleep(0.03); self.put(x, y); time.sleep(0.07)
            for _ in range(abs(amount) if self.p else 0): self.mine(); self.p.scroll(1 if amount > 0 else -1)
            time.sleep(0.08)

    def _watch(self, p):
        """Людина взялась за мишку: віддаємо їй одразу, з того місця, де вона її лишила."""
        busy = bool(self.idle and self.idle.on)
        while True:
            time.sleep(0.03)
            with self.lock:
                if self.p is not p: return
                now = ask("cursorpos")
                if "x" not in now:      # місця курсора цей менеджер вікон не каже: віримо, що людина ворухнулась
                    if self.idle and self.idle.on and not busy: self.leave(home=False); return
                    busy = bool(self.idle and self.idle.on); continue
                dx, dy = now["x"] - self.x, now["y"] - self.y
                if abs(dx) > 4 or abs(dy) > 4:
                    if "x" in self.was: self.was = {"x": self.was["x"] + dx, "y": self.was["y"] + dy}
                    self.leave(); return
                if self.down and time.monotonic() - self.since > SAFE:
                    for b in list(self.down): self.button(b, False)

    def leave(self, home=True):
        """Відпускаємо все й повертаємо курсор людині."""
        with self.lock:
            p, self.p = self.p, None
            if not p: return
            try:
                for b in list(self.down): self.mine(); p.button(b, False)
            except OSError: pass
            self.down.clear(); self.mine()
            # поки курсор вертається, фокус не ходить за ним: інакше набране піде у вікно під ним, а не в натиснуте
            lua("hl.config({ input = { follow_mouse = 0 } })")
            if home and "x" in self.was: do("hl.dsp.cursor.move({ x = %d, y = %d })" % (self.was["x"], self.was["y"])); time.sleep(0.05)
            ok = lua(self.back); p.close(); self.mine()
            try: self.guard.stdin.write(b"ok\n" if ok else b"no\n"); self.guard.stdin.close()
            except OSError: pass
            self.tell(False)


def under(x, y):
    """Вікно, яке видно в цій точці, або None."""
    on = {m["activeWorkspace"]["id"] for m in ask("monitors") or []} | {m["specialWorkspace"]["id"] for m in ask("monitors") or [] if m.get("specialWorkspace", {}).get("id")}
    hit = [w for w in ask("clients") or [] if w.get("mapped") and not w.get("hidden") and w["workspace"]["id"] in on and w["at"][0] <= x < w["at"][0] + w["size"][0] and w["at"][1] <= y < w["at"][1] + w["size"][1]]
    return min(hit, key=lambda w: (not w.get("pinned"), not w.get("floating"), not w.get("fullscreen"), w.get("focusHistoryID", 99)), default=None)

def key(address, mods, code):
    """Клавіша просто у вікно, не забираючи клавіатуру в людини."""
    return do('hl.dsp.send_shortcut({ mods = "%s", key = "%s", window = "address:%s" })' % (mods, code, address))

def paste(hand, address, text, term, enter=False):
    """Текст у вікно, поки людина друкує в іншому. Буфер обміну бачить лише вікно з фокусом, тож чекаємо паузу між її натисками,
    на мить переходимо туди, вставляємо й вертаємось. Її буфер потім такий, як був."""
    if hand.idle and not hand.idle.rest.wait(15): return False      # друкує без упину: не ризикуємо, щоб її літери пішли не туди
    run = lambda c, **k: subprocess.run(c, capture_output=True, timeout=4, **k)
    kinds = run(["wl-paste", "-l"]).stdout.decode(errors="replace").split("\n")
    kind = next((k for k in ("image/png", "text/plain;charset=utf-8", "text/plain") if k in kinds), None)
    old = run(["wl-paste", "-n", "-t", kind]).stdout if kind else None
    put = lambda data, *a: subprocess.run(["wl-copy", *a], input=data, timeout=4, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    put(text.encode(), "-t", "text/plain;charset=utf-8"); time.sleep(0.05)
    if hand.idle: hand.idle.rest.wait(2)
    user = ask("activewindow").get("address"); warps, follow = option("cursor:no_warps"), option("input:follow_mouse")
    focus = lambda a: do('hl.dsp.focus({ window = "address:%s" })' % a)
    lua("hl.config({ cursor = { no_warps = true }, input = { follow_mouse = 0 } })")
    try:
        hand.mine(); ok = focus(address); time.sleep(0.05)
        ok = ok and key(address, "CTRL SHIFT" if term else "CTRL", "code:55"); time.sleep(0.05)
    finally:
        if user and user != address: focus(user)
        lua("hl.config({ cursor = { no_warps = %s }, input = { follow_mouse = %d } })" % ("true" if warps else "false", 1 if follow is None else follow)); hand.mine()
    time.sleep(0.35)
    if ok and enter: ok = key(address, "", "code:36")
    if kind: put(old, "-t", kind)
    else: subprocess.run(["wl-copy", "-c"], timeout=4)
    return ok
