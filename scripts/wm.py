#!/usr/bin/env python3
"""Спільна мова з менеджером вікон. Оболонка говорить як із Hyprland, а тут це перекладається для niri, Sway, driftwm і, скільки можна, решти.
  wm.py name                      як він зветься
  wm.py watch                     стан рядками JSON, щойно щось змінилось; зі stdin приймає дії
  wm.py -j clients|monitors|activewindow|cursorpos|devices|binds     те саме, що в hyprctl
  wm.py paint                     оновити рамку й курсор
  wm.py dispatch 'hl.dsp…' | switchxkblayout all next | reload | locked
У самому Hyprland цей файл лише називає його: там усе йде напряму."""
import json, os, re, select, signal, socket, struct, subprocess, sys, time
import vptr

RUN = os.environ.get("XDG_RUNTIME_DIR", "")
HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KNOWN = {"hyprland": "Hyprland", "niri": "niri", "sway": "Sway", "swayfx": "Sway", "driftwm": "driftwm", "labwc": "labwc", "wayfire": "Wayfire", "river": "river"}


class Cant(Exception): pass


def owner():
    """Хто тримає цей екран. Змінні середовища брешуть після зміни сеансу, а сокет ні."""
    name = os.environ.get("WAYLAND_DISPLAY", "wayland-0")
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.settimeout(3); s.connect(name if name.startswith("/") else os.path.join(RUN, name))
            return struct.unpack("3i", s.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))[0]
    except OSError: return 0


def name():
    got = ""
    try: got = open(f"/proc/{owner()}/comm").read().strip()
    except OSError: pass
    for raw in (got, *os.environ.get("XDG_CURRENT_DESKTOP", "").split(":")):
        k = re.sub(r"^\.|-wra.*$", "", raw).lower()
        if k in KNOWN: return KNOWN[k]
    for var, n in (("NIRI_SOCKET", "niri"), ("SWAYSOCK", "Sway"), ("HYPRLAND_INSTANCE_SIGNATURE", "Hyprland")):
        if os.path.exists(os.environ.get(var, "")) or n == "Hyprland" and os.environ.get(var): return n
    return re.sub(r"[^\w .-]", "", got)[:20] or "Wayland"


def dial(path):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(4); s.connect(path); return s


class Lines:
    """Сокет, де кожен рядок окремий JSON."""
    def __init__(self, path): self.s, self.buf = dial(path), b""
    def fileno(self): return self.s.fileno()
    def send(self, o): self.s.sendall(json.dumps(o).encode() + b"\n")
    def line(self):
        while b"\n" not in self.buf: self.more()
        l, self.buf = self.buf.split(b"\n", 1); return json.loads(l)
    def more(self):
        got = self.s.recv(1 << 16)
        if not got: raise EOFError
        self.buf += got
    def rest(self):
        """Усе, що вже прийшло."""
        self.more(); out = []
        while b"\n" in self.buf: out.append(self.line())
        return out


class Wm:
    """Що вміє кожен. Вікно: id, app, title, pid, space, out, focused, hist, float, full і, якщо відомо, x y w h."""
    kind = "other"
    def state(self): raise NotImplementedError
    def events(self): return None
    def heard(self, src): return True
    def one(self, wid):
        w = next((w for w in self.state()["wins"] if (w["id"] == wid if wid is not None else w["focused"])), None)
        if not w: raise Cant("There is no such window.")
        return w
    def step(self, by):
        st = self.state(); m = next((m for m in st["mons"] if m["focused"]), st["mons"][0])
        have = sorted({s["id"] for s in st["spaces"] if s["out"] == m["name"]}); n = m["space"]
        later = [i for i in have if i > n] if by > 0 else [i for i in reversed(have) if i < n]
        if later: self.go(later[0], None)
    def cant(self, *a): raise Cant(f"{self.title} cannot do that.")
    empty = go = output = focus = close = full = maxi = floating = pin = centre = shift = move = hide = layout = reload = cant
    def quit(self): os.kill(owner(), signal.SIGTERM)
    def cursor(self): return {}
    def binds(self): return []
    def keyboard(self): return {}


class Niri(Wm):
    title = kind = "niri"
    def ask(self, what):
        c = Lines(os.environ.get("NIRI_SOCKET") or next(os.path.join(RUN, f) for f in sorted(os.listdir(RUN)) if f.startswith("niri.") and f.endswith(".sock")))
        try: c.send(what); got = c.line()
        finally: c.s.close()
        if "Ok" not in got: raise Cant(str(got.get("Err", got)))
        got = got["Ok"]; return next(iter(got.values())) if isinstance(got, dict) else got
    def act(self, name, **a): self.ask({"Action": {name: a}})

    def state(self):
        spaces, wins, outs = self.ask("Workspaces"), self.ask("Windows"), self.ask("Outputs")
        try: kb = self.ask("KeyboardLayouts"); lay = kb["names"][kb["current_idx"]]
        except (Cant, KeyError, IndexError): lay = ""
        by = {s["id"]: s for s in spaces}; at = {s["output"]: s for s in spaces if s["is_active"]}
        when = lambda w: (lambda t: (t.get("secs", 0), t.get("nanos", 0)) if t else (0, 0))(w.get("focus_timestamp"))
        order = {w["id"]: i for i, w in enumerate(sorted(wins, key=lambda w: (not w["is_focused"], [-x for x in when(w)])))}
        out = []
        for w in wins:
            s = by.get(w["workspace_id"]) or {}; o = (outs.get(s.get("output")) or {}).get("logical") or {}; l = w.get("layout") or {}
            x = {"id": w["id"], "app": w.get("app_id") or "", "title": w.get("title") or "", "pid": w.get("pid") or 0, "space": s.get("idx", 0), "out": s.get("output") or "",
                 "focused": w["is_focused"], "hist": order[w["id"]], "float": w.get("is_floating", False), "full": bool(o) and list(l.get("window_size") or []) == [o["width"], o["height"]]}
            p, off, size = l.get("tile_pos_in_workspace_view"), l.get("window_offset_in_tile") or [0, 0], l.get("window_size")
            if p and size and o: x.update(x=round(o["x"] + p[0] + off[0]), y=round(o["y"] + p[1] + off[1]), w=size[0], h=size[1])
            out.append(x)
        full = {w["id"] for w in out if w["full"]}
        mons = [{"name": n, "scale": o["logical"]["scale"], "x": o["logical"]["x"], "y": o["logical"]["y"], "w": o["logical"]["width"], "h": o["logical"]["height"],
                 "focused": bool(at.get(n, {}).get("is_focused")), "space": at.get(n, {}).get("idx", 0), "full": at.get(n, {}).get("active_window_id") in full,
                 "seen": [w["id"] for w in wins if w["workspace_id"] == at.get(n, {}).get("id")]} for n, o in sorted(outs.items()) if o.get("logical")]
        return {"mons": mons, "wins": out, "layout": lay, "spaces": [{"id": s["idx"], "name": s.get("name") or str(s["idx"]), "out": s["output"], "wins": [w["id"] for w in wins if w["workspace_id"] == s["id"]]}
                for s in sorted(spaces, key=lambda s: (s["output"] or "", s["idx"])) if s["output"]]}

    def events(self):
        c = Lines(os.environ["NIRI_SOCKET"]); c.send("EventStream"); c.line(); self.cast = {}; return c
    def heard(self, src):
        """Список показів екрана приходить лише подією."""
        hit = False
        for e in src.rest():
            k = next(iter(e)); v = e[k]; hit = True
            if k == "CastsChanged": self.cast = {c["stream_id"]: c.get("is_active", True) for c in v.get("casts", [])}
            elif k == "CastStartedOrChanged": c = v["cast"]; self.cast[c["stream_id"]] = c.get("is_active", True)
            elif k == "CastStopped": self.cast.pop(v.get("stream_id"), None)
            elif k == "ConfigLoaded": self.fresh = True
        return hit

    def go(self, n, out):
        if out: self.output(out)
        self.act("FocusWorkspace", reference={"Index": n})
    def output(self, name): self.act("FocusMonitor", output=name)
    def empty(self):
        st = self.state(); m = next(m for m in st["mons"] if m["focused"])
        self.go(next((s["id"] for s in st["spaces"] if s["out"] == m["name"] and not s["wins"]), m["space"]), None)
    def focus(self, w): self.act("FocusWindow", id=w)
    def close(self, w): self.act("CloseWindow", id=w)
    def full(self, w): self.act("FullscreenWindow", id=w)
    def maxi(self, w): self.act("MaximizeWindowToEdges", id=w)
    def floating(self, w): self.act("ToggleWindowFloating", id=w)
    def centre(self, w): self.act("CenterWindow", id=w)
    def shift(self, d, w):
        if w is not None: self.focus(w)
        self.act({"l": "MoveColumnLeft", "r": "MoveColumnRight", "u": "MoveWindowUp", "d": "MoveWindowDown"}[d])
    def move(self, n, w, follow):
        if n == "empty":
            st = self.state(); out = self.one(w)["out"]; n = max(s["id"] for s in st["spaces"] if s["out"] == out)
        self.act("MoveWindowToWorkspace", window_id=w, reference={"Index": n}, focus=follow)
    def layout(self): self.act("SwitchLayout", layout="Next")
    def reload(self): self.act("LoadConfigFile")
    def quit(self): self.act("Quit", skip_confirmation=True)

    def binds(self):
        import wmkeys
        return wmkeys.niri_binds()
    def keyboard(self):
        import wmkeys
        return wmkeys.niri_keyboard()


class Sway(Wm):
    title = kind = "Sway"
    kind = "sway"
    @staticmethod
    def put(s, kind, body=""): b = body.encode(); s.sendall(b"i3-ipc" + struct.pack("<II", len(b), kind) + b)
    @staticmethod
    def get(s):
        def take(n):
            d = b""
            while len(d) < n:
                g = s.recv(n - len(d))
                if not g: raise EOFError
                d += g
            return d
        h = take(14); n, kind = struct.unpack("<II", h[6:]); return kind, json.loads(take(n) or b"null")
    def ask(self, kind, body=""):
        with dial(os.environ["SWAYSOCK"]) as s: self.put(s, kind, body); return self.get(s)[1]
    def run(self, cmd):
        bad = [r for r in self.ask(0, cmd) or [] if not r.get("success")]
        if bad: raise Cant(bad[0].get("error", "Sway did not accept that."))

    def state(self):
        tree, outs, spaces = self.ask(4), self.ask(3), self.ask(1); wins = []; order = {}
        def old(c):      # порядок фокусу: Sway тримає його в кожному вузлі
            kids = {k["id"]: k for k in c.get("nodes", []) + c.get("floating_nodes", [])}
            if not kids and c.get("pid"): order.setdefault(c["id"], len(order))
            for i in c.get("focus", []):
                if i in kids: old(kids[i])
        old(tree)
        def walk(c, out, space, flo):
            if c["type"] == "output": out = c["name"]
            if c["type"] == "workspace": space = c.get("num", 0) if c["name"] != "__i3_scratch" else -99
            if c.get("pid") and c["type"] in ("con", "floating_con") and not c.get("nodes"):
                r, d = c["rect"], c.get("window_rect", {})
                wins.append({"id": c["id"], "app": c.get("app_id") or (c.get("window_properties") or {}).get("class") or "", "title": c.get("name") or "", "pid": c["pid"], "space": space, "out": out,
                             "focused": c["focused"], "hist": order.get(c["id"], 99), "float": flo, "full": c.get("fullscreen_mode", 0) > 0, "x": r["x"] + d.get("x", 0), "y": r["y"] + d.get("y", 0), "w": d.get("width") or r["width"], "h": d.get("height") or r["height"]})
            for k in c.get("nodes", []): walk(k, out, space, flo)
            for k in c.get("floating_nodes", []): walk(k, out, space, True)
        walk(tree, "", 0, False)
        shown = {s["output"]: s for s in spaces if s["visible"]}
        mons = [{"name": o["name"], "scale": o["scale"], "x": o["rect"]["x"], "y": o["rect"]["y"], "w": o["rect"]["width"], "h": o["rect"]["height"], "focused": o["focused"], "space": shown.get(o["name"], {}).get("num", 0),
                 "full": any(w["full"] and w["out"] == o["name"] and w["space"] == shown.get(o["name"], {}).get("num") for w in wins),
                 "seen": [w["id"] for w in wins if w["out"] == o["name"] and w["space"] == shown.get(o["name"], {}).get("num")]} for o in outs if o["active"]]
        kb = next((i for i in self.ask(100) if i["type"] == "keyboard" and i.get("xkb_active_layout_name") and "irtual" not in i["name"]), {})
        return {"mons": mons, "wins": wins, "layout": kb.get("xkb_active_layout_name", ""),
                "spaces": [{"id": s["num"], "name": s["name"], "out": s["output"], "wins": [w["id"] for w in wins if w["space"] == s["num"]]} for s in spaces]}

    def events(self):
        s = dial(os.environ["SWAYSOCK"]); self.put(s, 2, json.dumps(["workspace", "window", "output", "input"])); self.get(s); return s
    def heard(self, src):
        kind, e = self.get(src)
        if kind & 0xff == 0 and e.get("change") == "reload": self.fresh = True
        return True

    def at(self, w, cmd): self.run((f"[con_id={w}] " if w is not None else "") + cmd)
    def go(self, n, out):
        # стіл відкривається на тому моніторі, де його попросили
        if out and len(self.ask(3)) > 1: self.output(out); self.run(f"workspace number {n}"); self.run(f'move workspace to output "{out}"')
        else: self.run(f"workspace number {n}")
    def output(self, name): self.run(f'focus output "{name}"')
    def empty(self): self.run(f"workspace number {self.free()}")
    def free(self):
        busy = {s["num"] for s in self.ask(1)}; return next(i for i in range(1, 200) if i not in busy)
    def focus(self, w): self.at(w, "focus")
    def close(self, w): self.at(w, "kill")
    def full(self, w): self.at(w, "fullscreen toggle")
    def floating(self, w): self.at(w, "floating toggle")
    def pin(self, w): self.at(w, "sticky toggle")
    def centre(self, w): self.at(w, "move position center")
    def shift(self, d, w): self.at(w, "move " + {"l": "left", "r": "right", "u": "up", "d": "down"}[d])
    def hide(self, w): self.at(w, "move scratchpad")
    def move(self, n, w, follow):
        n = self.free() if n == "empty" else n; self.at(w, f"move container to workspace number {n}")
        if follow: self.run(f"workspace number {n}")
    def layout(self): self.run("input type:keyboard xkb_switch_layout next")
    def reload(self): self.run("reload")
    def quit(self): self.run("exit")

    def binds(self):
        import wmkeys
        return wmkeys.sway_binds(self.ask(9).get("config", ""))
    def keyboard(self):
        import wmkeys
        return wmkeys.sway_keyboard(self.ask(9).get("config", ""))


class Drift(Wm):
    """Безмежне полотно: столів нема, їхнє місце займають закладки, а «на столі» означає «зараз видно»."""
    title = kind = "driftwm"
    def path(self): return os.environ.get("DRIFTWM_SOCKET") or os.path.join(RUN, "driftwm", f"ipc-{os.environ.get('WAYLAND_DISPLAY', 'wayland-0')}.sock")
    def ask(self, what):
        c = Lines(self.path())
        try: c.send(what); got = c.line()
        finally: c.s.close()
        if "Ok" not in got: raise Cant(str(got.get("Err", got)))
        got = got["Ok"]; return next(iter(got.values())) if isinstance(got, dict) else got
    def act(self, a): self.ask({"Action": a})
    def marks(self):
        b = self.ask({"Bookmark": {}}); return [(n, b[n]) for n in sorted(b, key=lambda n: (not n.isdigit(), int(n) if n.isdigit() else 0, n))]

    def state(self):
        st, marks = self.ask("State"), self.marks(); number = {n: i + 1 for i, (n, _) in enumerate(marks)}
        place = {o["name"]: o for o in vptr.outputs()}; mons, wins = [], []; top = len(st["windows"])
        focus = (self.ask({"Focus": None}) or {}).get("id")
        for o in st["outputs"]:
            p = place.get(o["name"], {}); mons.append({"name": o["name"], "scale": p.get("scale", 1), "x": p.get("x", 0), "y": p.get("y", 0), "w": o["size"][0], "h": o["size"][1],
                "focused": bool(o["active"]), "space": number.get(o.get("active_bookmark"), 0), "full": False, "seen": [], "cam": o["camera"], "zoom": o["zoom"]})
        here = next((m for m in mons if m["focused"]), mons[0] if mons else None)
        for i, w in enumerate(st["windows"]):
            if w.get("is_widget"): continue
            (cx, cy), (sw, sh) = w["position"], w["size"]; x = {"id": w["id"], "app": w.get("app_id") or "", "title": w.get("title") or "", "pid": w.get("pid") or 0, "space": 0, "out": here["name"] if here else "",
                "focused": w["id"] == focus, "hist": 0 if w["id"] == focus else top - i, "float": True, "full": False}
            for m in mons:
                z = m["zoom"]; l = (cx - m["cam"][0]) * z + m["w"] / 2 - sw * z / 2; t = m["h"] / 2 - (cy - m["cam"][1]) * z - sh * z / 2
                if l < m["w"] and t < m["h"] and l + sw * z > 0 and t + sh * z > 0:
                    m["seen"].append(w["id"]); x.update(out=m["name"], x=round(m["x"] + l), y=round(m["y"] + t), w=round(sw * z), h=round(sh * z))
            near = min(marks, key=lambda b: (b[1][0] - cx) ** 2 + (b[1][1] - cy) ** 2, default=None)
            if near and here and abs(near[1][0] - cx) < here["w"] / 2 and abs(near[1][1] - cy) < here["h"] / 2: x["space"] = number[near[0]]
            wins.append(x)
        for w in st.get("fullscreen") or []:
            m = next((m for m in mons if m["name"] == w["output"]), here); m["full"] = True; m["seen"].append(w["id"])
            wins.append({"id": w["id"], "app": w.get("app_id") or "", "title": w.get("title") or "", "pid": w.get("pid") or 0, "space": 0, "out": m["name"], "focused": w["id"] == focus, "hist": 0 if w["id"] == focus else top, "float": True, "full": True, "x": m["x"], "y": m["y"], "w": m["w"], "h": m["h"]})
        for w in st.get("pinned") or []:
            wins.append({"id": w["id"], "app": w.get("app_id") or "", "title": w.get("title") or "", "pid": w.get("pid") or 0, "space": 0, "out": w.get("output") or "", "focused": w["id"] == focus, "hist": 0 if w["id"] == focus else top, "float": True, "full": False})
        return {"mons": mons, "wins": wins, "layout": st.get("layout", ""), "spaces": [{"id": number[n], "name": n, "out": "", "wins": [w["id"] for w in wins if w["space"] == number[n]]} for n, _ in marks]}

    def events(self):
        c = Lines(self.path()); c.send("Subscribe"); c.line(); return c
    def heard(self, src): return bool(src.rest())

    def go(self, n, out):
        m = self.marks()
        if not 0 < n <= len(m): raise Cant("There is no such bookmark.")
        self.act("go-to-bookmark " + m[n - 1][0])
    def step(self, by):
        st = self.state(); m = next(m for m in st["mons"] if m["focused"]); k = len(st["spaces"])
        if k: self.go((m["space"] - 1 + by) % k + 1 if m["space"] else 1, None)
    def output(self, name): pass
    was = None
    def empty(self):
        """Порожній стіл тут просто вільне місце полотна, праворуч від усіх вікон."""
        st = self.state(); m = next(m for m in st["mons"] if m["focused"])
        if not m["seen"]: return
        self.was = m["cam"]; right = max((w["position"][0] + w["size"][0] / 2 for w in self.ask("State")["windows"]), default=0)
        self.ask({"Camera": [right + m["w"], m["cam"][1]]})
    def back(self):
        if self.was: self.ask({"Camera": self.was}); self.was = None
    def focus(self, w): self.ask({"Focus": w})
    def close(self, w): self.ask({"Close": w})
    def on(self, w, a):
        if w is not None: self.focus(w)
        self.act(a)
    def full(self, w): self.on(w, "toggle-fullscreen")
    def maxi(self, w): self.on(w, "maximize-window")
    def centre(self, w): self.on(w, "center-window")
    def pin(self, w): self.on(w, "toggle-pin-to-screen")
    def shift(self, d, w): self.on(w, "move-to-snap " + {"l": "left", "r": "right", "u": "up", "d": "down"}[d])
    def move(self, n, w, follow):
        m = self.marks()
        if n == "empty" or not 0 < n <= len(m): raise Cant("There is no such bookmark.")
        self.on(w, "move-to-bookmark " + m[n - 1][0])
        if follow: self.go(n, None)
    def layout(self): self.act("switch-layout next")
    def reload(self): self.act("reload-config")
    def quit(self): self.act("quit")
    def cursor(self): c = self.ask("Cursor"); return {"x": round(c["x"]), "y": round(c["y"])}
    def binds(self):
        import wmkeys
        return [wmkeys.seen(b["trigger"], b["action"]) for b in self.ask("Bindings")["keys"]]
    def keyboard(self):
        import wmkeys
        return wmkeys.drift_keyboard()


class Other(Wm):
    """Решта: вікна через спільний протокол панелей, столи оболонка бере сама."""
    def __init__(self, title): self.title = title
    def state(self):
        outs = vptr.outputs(); wins = []; t = vptr.Windows()
        try:
            for w in t.list():
                on = w["outs"][0] if w["outs"] else ""
                wins.append({"id": w["id"], "app": w["app"], "title": w["title"], "pid": 0, "space": 1, "out": on, "focused": w["active"], "hist": 0 if w["active"] else 9, "float": False, "full": w["full"]})
        finally: t.close()
        on = next((w["out"] for w in wins if w["focused"]), "") or (outs[0]["name"] if outs else "")
        return {"mons": [{**o, "focused": o["name"] == on, "space": 1, "full": any(w["full"] and w["focused"] and w["out"] == o["name"] for w in wins), "seen": [w["id"] for w in wins if w["out"] == o["name"]]} for o in outs], "wins": wins, "layout": "", "spaces": []}
    def tell(self, w, what):
        t = vptr.Windows()
        try:
            w = self.one(None)["id"] if w is None else w
            if not t.tell(w, what): raise Cant("There is no such window.")
        finally: t.close()
    def output(self, name): pass
    def empty(self): pass
    def focus(self, w): self.tell(w, "focus")
    def close(self, w): self.tell(w, "close")
    def full(self, w): self.tell(w, "full")
    def maxi(self, w): self.tell(w, "maxi")
    def hide(self, w): self.tell(w, "hide")
    def reload(self):
        if self.title == "labwc": os.kill(owner(), signal.SIGHUP)


def find():
    n = name(); return {"niri": Niri, "Sway": Sway, "driftwm": Drift}.get(n, lambda: Other(n))()


# ── мова Hyprland ──
def num(t): return int(t, 16) if t.startswith("0x") else int(t)

def dispatch(wm, lua):
    """Розуміє рівно ті вирази, які пише оболонка."""
    lua = lua.strip(); what = re.match(r"hl\.dsp\.([\w.]+)\((.*)\)$", lua, re.S)
    if not what: raise Cant("Not a known command.")
    what, body = what.groups()
    arg = lambda k: (lambda m: m and (m[1] if m[1] is not None else m[2]))(re.search(r'\b%s\s*=\s*(?:"([^"]*)"|([\w.+-]+))' % k, body))
    w = arg("window"); w = num(w.split("address:")[-1]) if w else None; to = arg("workspace")
    if what == "focus":
        if w is not None: return wm.focus(w)
        if arg("monitor"): return wm.output(arg("monitor"))
        if arg("direction"): raise Cant("Not here.")
        if to == "empty": return wm.empty()
        if to and re.fullmatch(r"[em][+-]1", to): return wm.step(1 if "+" in to else -1)
        if to and to.isdigit():
            on = next((m["name"] for m in wm.state()["mons"] if m["focused"]), None) if arg("on_current_monitor") else None
            return wm.go(int(to), on)
    elif what == "exit": return wm.quit()
    elif what == "cursor.move":
        p = vptr.Pointer()
        try: p.place(int(arg("x")), int(arg("y")))
        finally: p.close()
        return
    elif what == "send_shortcut": return shortcut(wm, arg("mods") or "", arg("key"), w)
    elif what == "window.close": return wm.close(w)
    elif what == "window.float": return wm.floating(w)
    elif what == "window.pin": return wm.pin(w)
    elif what == "window.center": return wm.centre(w)
    elif what == "window.fullscreen": return (wm.maxi if arg("mode") == "maximized" else wm.full)(w)
    elif what == "window.move":
        if arg("direction"): return wm.shift(arg("direction"), w)
        if to and to.startswith("special"): return wm.hide(w)
        if to and re.fullmatch(r"[em][+-]1", to): to = str(max(1, wm.one(w)["space"] + (1 if "+" in to else -1)))
        if to == "empty" or to and to.isdigit(): return wm.move(to if to == "empty" else int(to), w, arg("follow") != "false")
    raise Cant("Not a known command.")


CODES = {"code:55": "v", "code:36": "Return", "code:23": "Tab", "code:9": "Escape", "code:22": "BackSpace"}
def shortcut(wm, mods, key, w):
    """Клавішу просто у вікно вміє лише Hyprland. Тут на мить переходимо туди й вертаємось."""
    st = wm.state(); was = next((x["id"] for x in st["wins"] if x["focused"]), None); away = w is not None and was != w
    if away: wm.focus(w); time.sleep(0.08)
    k = vptr.Keyboard()
    try: k.press(CODES.get(key, key), [m for m in mods.split() if m])
    finally: k.close()
    if away and was is not None: time.sleep(0.05); wm.focus(was)


def client(w, on=None):
    """on: стіл, на якому вікно видно просто зараз (на полотні це не його закладка)."""
    seen = "x" in w; w = {**w, "space": w["space"] if on is None else on}
    return {"address": hex(w["id"]), "mapped": True, "hidden": w["space"] == -99 or not seen, "at": [w["x"], w["y"]] if seen else [-1, -1], "size": [w["w"], w["h"]] if seen else [0, 0], "workspace": {"id": w["space"], "name": str(w["space"])},
            "class": w["app"], "initialClass": w["app"], "title": w["title"], "initialTitle": "", "pid": w["pid"], "focusHistoryID": w["hist"], "floating": w["float"], "pinned": False, "fullscreen": 2 if w["full"] else 0, "monitor": w["out"]}

def answer(wm, what):
    if what == "clients": 
        st = wm.state(); on = {i: m["space"] for m in st["mons"] for i in m["seen"]}
        return [client(w, on.get(w["id"])) for w in st["wins"]]
    if what == "activewindow": return next((client(w) for w in wm.state()["wins"] if w["focused"]), {})
    if what == "monitors":
        return [{"id": i, "name": m["name"], "x": m["x"], "y": m["y"], "width": round(m["w"] * m["scale"]), "height": round(m["h"] * m["scale"]), "scale": m["scale"], "transform": 0, "focused": m["focused"],
                 "activeWorkspace": {"id": m["space"], "name": str(m["space"])}, "specialWorkspace": {"id": 0, "name": ""}} for i, m in enumerate(wm.state()["mons"])]
    if what == "cursorpos": return wm.cursor()
    if what == "binds": return wm.binds()
    if what == "devices": return {"keyboards": [{"main": True, "active_keymap": wm.state()["layout"] or "?", **wm.keyboard()}]}
    return {}


def locked():
    """Стан замка знає сама оболонка."""
    try: return subprocess.run(["qs", "-p", HOME, "ipc", "call", "lock", "state"], capture_output=True, text=True, timeout=4).stdout.strip()
    except (OSError, subprocess.TimeoutExpired): return "false"


# ── постійний зв'язок для оболонки ──
def watch(wm):
    last, src, due, tries = None, None, 0.0, 0; wm.cast, wm.fresh = {}, False
    os.set_blocking(0, False); typed = b""
    while True:
        if src is None:
            try: src = wm.events(); tries = 0
            except (OSError, EOFError, KeyError, StopIteration):
                tries += 1
                if tries > 20: return
                time.sleep(0.5); continue
        now = time.monotonic()
        if due <= now:
            due = float("inf") if src is not None else now + 1.5
            try:
                st = wm.state(); st["cast"] = any(wm.cast.values()); line = json.dumps(st, ensure_ascii=False)
                if line != last: last = line; print(line, flush=True)
                if wm.fresh: wm.fresh = False; print('{"event":"reloaded"}', flush=True)
            except (OSError, EOFError, Cant, KeyError, StopIteration): due = now + 1
        ready = select.select([0] + ([src] if src is not None else []), [], [], max(0, min(due - time.monotonic(), 3600)))[0]
        if 0 in ready:
            got = os.read(0, 65536)
            if not got: return      # оболонки вже нема
            typed += got
            while b"\n" in typed:
                l, typed = typed.split(b"\n", 1)
                try: c = json.loads(l); getattr(wm, {"go": "go", "output": "output", "empty": "empty", "back": "back", "focus": "focus", "layout": "layout", "reload": "reload", "quit": "quit"}[c[0]])(*c[1:])
                except (OSError, EOFError, Cant, KeyError, ValueError, TypeError, AttributeError, StopIteration) as e: print("wm:", c if "c" in dir() else l, e, file=sys.stderr, flush=True)
            due = min(due, time.monotonic() + 0.02)
        if src is not None and src in ready:
            # кілька подій поспіль збираємо в одну відповідь
            try: wm.heard(src) and (due := min(due, time.monotonic() + 0.015))
            except (EOFError, OSError, ValueError): src = None; due = time.monotonic() + 0.3


def main(a):
    raw = "-j" in a; a = [x for x in a if x != "-j"]; what = a[0] if a else ""
    if what == "name": return print(name())
    wm = find()
    try:
        if what == "watch": watch(wm)
        elif what == "dispatch": dispatch(wm, a[1]); print("ok")
        elif what == "switchxkblayout": wm.layout(); print("ok")
        elif what == "reload":
            import wmkeys
            wmkeys.write(wm.kind); wm.reload(); print("ok")
        elif what == "paint":      # змінився вигляд: рамка або курсор
            import wmkeys
            wmkeys.write(wm.kind)
            if wm.kind == "sway": [wm.run(l) for l in wmkeys.sway_look()]
        elif what == "locked": print(locked())
        elif what == "cursorpos" and not raw: c = wm.cursor(); print(f"{c['x']}, {c['y']}" if c else "")
        elif what in ("eval", "keyword", "setcursor", "dismissnotify"): print("ok")
        else: print(json.dumps(answer(wm, what), ensure_ascii=False))
    except Cant as e: print(e); return 1
    except (OSError, EOFError, KeyError, StopIteration) as e: print(f"{wm.title}: {e}", file=sys.stderr); return 1


if __name__ == "__main__":
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    sys.exit(main(sys.argv[1:]))
