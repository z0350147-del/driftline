"""Віртуальні мишка й клавіатура через Wayland (zwlr_virtual_pointer_v1, zwp_virtual_keyboard_v1). Для композитора це справжній пристрій: рух оновлює,
над чим курсор, а клац доходить до вікна. Не треба ні демона, ні доступу до /dev/uinput."""
import array, os, socket, struct, tempfile, time

BUTTONS = {"left": 0x110, "right": 0x111, "middle": 0x112}

class Wayland:
    """Рівно стільки протоколу, скільки треба цим двом пристроям."""
    def __init__(self):
        d, name = os.environ.get("XDG_RUNTIME_DIR", ""), os.environ.get("WAYLAND_DISPLAY", "wayland-0")
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); self.s.settimeout(3)
        self.s.connect(name if name.startswith("/") else os.path.join(d, name))
        self.buf, self.next, self.found = b"", 3, {}
        self._send(1, 1, struct.pack("<I", 2)); self._send(1, 0, struct.pack("<I", 3))     # get_registry, sync
        for obj, op, data in self._events(3):
            if obj == 2 and op == 0:
                num, n = struct.unpack_from("<II", data)
                self.found[data[8:8 + n - 1].decode()] = num

    def _new(self): self.next += 1; return self.next
    def _send(self, obj, op, data=b""): self.s.sendall(struct.pack("<II", obj, (8 + len(data)) << 16 | op) + data)

    def _bind(self, num, iface):
        i = self._new(); name = iface.encode() + b"\0"
        self._send(2, 0, struct.pack("<II", num, len(name)) + name + b"\0" * (-len(name) % 4) + struct.pack("<II", 1, i))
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
