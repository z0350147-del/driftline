"""Віртуальні мишка й клавіатура через Wayland (zwlr_virtual_pointer_v1, zwp_virtual_keyboard_v1). Для композитора це справжній пристрій: рух оновлює,
над чим курсор, а клац доходить до вікна. Не треба ні демона, ні доступу до /dev/uinput."""
import array, os, socket, struct, tempfile, time, zlib

BUTTONS = {"left": 0x110, "right": 0x111, "middle": 0x112}

class Wayland:
    """Рівно стільки протоколу, скільки треба цим двом пристроям."""
    def __init__(self):
        d, name = os.environ.get("XDG_RUNTIME_DIR", ""), os.environ.get("WAYLAND_DISPLAY", "wayland-0")
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); self.s.settimeout(3)
        self.s.connect(name if name.startswith("/") else os.path.join(d, name))
        self.buf, self.next, self.found = b"", 3, {}
        self.many = []      # (назва, номер, версія): моніторів буває кілька
        self._send(1, 1, struct.pack("<I", 2)); self._send(1, 0, struct.pack("<I", 3))     # get_registry, sync
        for obj, op, data in self._events(3):
            if obj == 2 and op == 0:
                num, n = struct.unpack_from("<II", data); what = data[8:8 + n - 1].decode()
                self.found[what] = num; self.many.append((what, num, struct.unpack_from("<I", data, len(data) - 4)[0]))

    def _new(self): self.next += 1; return self.next
    def _send(self, obj, op, data=b""): self.s.sendall(struct.pack("<II", obj, (8 + len(data)) << 16 | op) + data)

    def _bind(self, num, iface, version=1):
        i = self._new(); name = iface.encode() + b"\0"
        self._send(2, 0, struct.pack("<II", num, len(name)) + name + b"\0" * (-len(name) % 4) + struct.pack("<II", version, i))
        return i

    def _events(self, until):
        """Події, доки не відповість sync з номером until."""
        while True:
            while len(self.buf) >= 8:
                obj, word = struct.unpack_from("<II", self.buf); size = word >> 16
                if len(self.buf) < size: break
                data, self.buf = self.buf[8:size], self.buf[size:]
                if obj == 1 and word & 0xffff == 0: raise OSError("Wayland refused the request")
                if obj == until: return
                yield obj, word & 0xffff, data
            got = self.s.recv(4096)
            if not got: raise OSError("Wayland closed the connection")
            self.buf += got

    def _round(self):
        i = self._new(); self._send(1, 0, struct.pack("<I", i))
        for _ in self._events(i): pass

    def _now(self): return int(time.monotonic() * 1000) & 0xffffffff

def keymap(syms):
    """Своя розкладка XKB рівно з потрібних клавіш, по одній на символ: i-й символ має код evdev i + 1."""
    codes = "".join(f"<K{i}> = {i + 9};" for i in range(len(syms)))
    keys = "".join(f"key <K{i}> {{ [ {s} ] }};" for i, s in enumerate(syms))
    return ("xkb_keymap {\nxkb_keycodes \"(unnamed)\" { minimum = 8; maximum = 255; %s };\n"
            "xkb_types \"(unnamed)\" { include \"complete\" };\nxkb_compatibility \"(unnamed)\" { include \"complete\" };\n"
            "xkb_symbols \"(unnamed)\" { %s };\n};\n" % (codes, keys)).encode() + b"\0"

class Keyboard(Wayland):
    """Набирає будь-які символи напряму: буфер обміну не чіпає й від твоєї розкладки не залежить (так само робить wtype)."""
    MODS = {"SHIFT": 1, "CTRL": 4, "ALT": 8, "SUPER": 64}

    def __init__(self):
        super().__init__()
        if "zwp_virtual_keyboard_manager_v1" not in self.found: raise OSError("the compositor has no virtual keyboard")
        manager = self._bind(self.found["zwp_virtual_keyboard_manager_v1"], "zwp_virtual_keyboard_manager_v1")
        seat = self._bind(self.found["wl_seat"], "wl_seat")
        self.id = self._new(); self._send(manager, 0, struct.pack("<II", seat, self.id))
        self._round()

    def _keymap(self, syms):
        text = keymap(syms)
        with tempfile.TemporaryFile(dir=os.environ.get("XDG_RUNTIME_DIR")) as f:
            f.write(text); f.flush()
            msg = struct.pack("<IIII", self.id, 16 << 16 | 0, 1, len(text))
            self.s.sendmsg([msg], [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [f.fileno()]))])
            self._round()

    def _tap(self, code, mods=0):
        now = lambda: int(time.monotonic() * 1000) & 0xffffffff
        self._send(self.id, 2, struct.pack("<IIII", mods, 0, 0, 0))
        self._send(self.id, 1, struct.pack("<III", now(), code + 1, 1)); self._send(self.id, 1, struct.pack("<III", now(), code + 1, 0))
        if mods: self._send(self.id, 2, struct.pack("<IIII", 0, 0, 0, 0))

    def type(self, text, newline_mods=0):
        special = {"\n": "Return", "\t": "Tab"}
        chars = list(text.replace("\r", ""))
        while chars:
            part, seen = [], []
            while chars and (chars[0] in seen or len(seen) < 100):
                c = chars.pop(0); part.append(c)
                if c not in seen: seen.append(c)
            self._keymap([special.get(c, f"U{ord(c):04X}") for c in seen])
            for c in part:
                self._tap(seen.index(c), newline_mods if c == "\n" else 0); time.sleep(0.004)
            self._round(); time.sleep(0.05)

    def press(self, key, mods=()):
        self._keymap([key.lower() if len(key) == 1 else key])
        self._tap(0, sum(self.MODS[m] for m in mods)); self._round(); time.sleep(0.05)

    def close(self):
        try: self._send(self.id, 3); self._round()
        except OSError: pass
        self.s.close()

class Pointer(Wayland):
    def __init__(self):
        super().__init__()
        if "zwlr_virtual_pointer_manager_v1" not in self.found: raise OSError("the compositor has no virtual pointer")
        manager = self._bind(self.found["zwlr_virtual_pointer_manager_v1"], "zwlr_virtual_pointer_manager_v1")
        self.id = self._new(); self._send(manager, 0, struct.pack("<II", 0, self.id))
        self._round()

    def nudge(self):
        """Крихітний рух туди й назад: вікно під курсором дізнається, що він тепер тут."""
        for d in (256, -256):      # 1 піксель у fixed 24.8
            self._send(self.id, 0, struct.pack("<Iii", self._now(), d, 0)); self._send(self.id, 4)
        self._round()

    def place(self, x, y):
        """Одразу в точку спільного простору моніторів: так рухають курсор там, де композитор сам цього не вміє."""
        l = outputs(); x0, y0 = min(o["x"] for o in l), min(o["y"] for o in l); w, h = max(o["x"] + o["w"] for o in l) - x0, max(o["y"] + o["h"] for o in l) - y0
        self._send(self.id, 1, struct.pack("<IIIII", self._now(), max(0, x - x0), max(0, y - y0), w, h)); self._send(self.id, 4); self._round()

    def button(self, name, down):
        self._send(self.id, 2, struct.pack("<III", self._now(), BUTTONS[name], 1 if down else 0)); self._send(self.id, 4); self._round()

    def scroll(self, notches):
        """Коліщатко: додатне крутить униз."""
        for _ in range(abs(notches)):
            step = 1 if notches > 0 else -1
            self._send(self.id, 5, struct.pack("<I", 0))                                    # джерело: коліщатко
            self._send(self.id, 7, struct.pack("<IIii", self._now(), 0, 15 * 256 * step, step)); self._send(self.id, 4)
            self._round(); time.sleep(0.03)

    def close(self):
        try: self._send(self.id, 8); self._round()
        except OSError: pass
        self.s.close()


def text_at(data, at=0):
    n = struct.unpack_from("<I", data, at)[0]; return data[at + 4:at + 4 + max(0, n - 1)].decode("utf-8", "replace")

class Outputs(Wayland):
    """Монітори: назва, місце й розмір у спільному просторі, масштаб."""
    def __init__(self):
        super().__init__(); self.all = {}
        man = self._bind(self.found["zxdg_output_manager_v1"], "zxdg_output_manager_v1", 2) if "zxdg_output_manager_v1" in self.found else 0
        for what, num, v in self.many:
            if what != "wl_output": continue
            i = self._bind(num, "wl_output", min(v, 4)); o = self.all[i] = {"name": "", "x": 0, "y": 0, "w": 0, "h": 0, "scale": 1, "px": (0, 0)}
            if man: x = self._new(); self._send(man, 1, struct.pack("<II", x, i)); self.all[x] = o
        self.man = man; self.logic = {k for k in self.all if man and any(self.all[k] is self.all[j] and j < k for j in self.all)}
        for _ in range(2): self._read()
    def _read(self):
        i = self._new(); self._send(1, 0, struct.pack("<I", i))
        for obj, op, data in self._events(i):
            o = self.all.get(obj)
            if o is None: continue
            if obj in self.logic:
                if op == 0: o["x"], o["y"] = struct.unpack("<ii", data[:8])
                elif op == 1: o["w"], o["h"] = struct.unpack("<ii", data[:8])
                elif op == 3: o["name"] = text_at(data)
            elif op == 1 and struct.unpack_from("<I", data)[0] & 1: o["px"] = struct.unpack_from("<ii", data, 4)
            elif op == 3: o["scale"] = struct.unpack("<i", data[:4])[0]
            elif op == 4: o["name"] = text_at(data)

def outputs():
    c = Outputs(); out = []
    try:
        for k, o in c.all.items():
            if k in c.logic: continue
            px = o.pop("px")
            if not o["w"]: o["w"], o["h"] = px[0] // o["scale"], px[1] // o["scale"]
            elif px[0]: o["scale"] = round(max(px) / max(o["w"], o["h"]) * 120) / 120      # дробовий масштаб wl_output округлює
            out.append(o)
    finally: c.s.close()
    return sorted(out, key=lambda o: (o["x"], o["y"]))

class Windows(Wayland):
    """Вікна через zwlr_foreign_toplevel_manager_v1: те саме, чим живуть панелі програм."""
    def __init__(self):
        super().__init__(); self.w, self.names = {}, {}
        if "zwlr_foreign_toplevel_manager_v1" not in self.found: raise OSError("the compositor does not list windows")
        for what, num, v in self.many:
            if what == "wl_output": self.names[self._bind(num, "wl_output", min(v, 4))] = ""
        self.seat = self._bind(self.found["wl_seat"], "wl_seat")
        self.man = self._bind(self.found["zwlr_foreign_toplevel_manager_v1"], "zwlr_foreign_toplevel_manager_v1", next(min(v, 3) for w, _, v in self.many if w == "zwlr_foreign_toplevel_manager_v1"))
        for _ in range(2): self._read()
    def _read(self):
        i = self._new(); self._send(1, 0, struct.pack("<I", i))
        for obj, op, data in self._events(i):
            if obj == self.man and op == 0: self.w[struct.unpack("<I", data[:4])[0]] = {"title": "", "app": "", "outs": [], "active": False, "full": False, "maxi": False}
            elif obj in self.names and op == 4: self.names[obj] = text_at(data)
            elif obj in self.w:
                w = self.w[obj]
                if op == 0: w["title"] = text_at(data)
                elif op == 1: w["app"] = text_at(data)
                elif op == 2: w["outs"].append(struct.unpack("<I", data[:4])[0])
                elif op == 4:
                    on = struct.unpack("<%dI" % (struct.unpack_from("<I", data)[0] // 4), data[4:4 + struct.unpack_from("<I", data)[0]]); w.update(maxi=0 in on, active=2 in on, full=3 in on)
                elif op == 6: del self.w[obj]
    def list(self):
        """Номерів протокол не дає, тож складаємо свій із назви: однаковий для того самого вікна щоразу."""
        seen, out = {}, []
        for h, w in self.w.items():
            k = (w["app"], w["title"]); seen[k] = seen.get(k, 0) + 1
            out.append({**w, "handle": h, "id": zlib.crc32(f"{k}{seen[k]}".encode()) or 1, "outs": [self.names.get(o, "") for o in w["outs"]]})
        return out
    def tell(self, wid, what):
        w = next((w for w in self.list() if w["id"] == wid), None)
        if not w: return False
        h = w["handle"]
        if what == "focus": self._send(h, 4, struct.pack("<I", self.seat))
        elif what == "close": self._send(h, 5)
        elif what == "hide": self._send(h, 2)
        elif what == "maxi": self._send(h, 1 if w["maxi"] else 0)
        elif what == "full": self._send(h, 9) if w["full"] else self._send(h, 8, struct.pack("<I", 0))
        self._round(); return True
    def close(self): self.s.close()
