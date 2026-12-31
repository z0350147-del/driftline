"""Віртуальна мишка через Wayland (zwlr_virtual_pointer_v1). Для композитора це справжній пристрій: рух оновлює,
над чим курсор, а клац доходить до вікна. Не треба ні демона, ні доступу до /dev/uinput."""
import os, socket, struct, time

BUTTONS = {"left": 0x110, "right": 0x111, "middle": 0x112}

class Pointer:
    def __init__(self):
        d, name = os.environ.get("XDG_RUNTIME_DIR", ""), os.environ.get("WAYLAND_DISPLAY", "wayland-0")
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); self.s.settimeout(3)
        self.s.connect(name if name.startswith("/") else os.path.join(d, name))
        self.buf, self.next, found = b"", 3, {}
        self._send(1, 1, struct.pack("<I", 2)); self._send(1, 0, struct.pack("<I", 3))     # get_registry, sync
        for obj, op, data in self._events(3):
            if obj == 2 and op == 0:
                num, n = struct.unpack_from("<II", data)
                found[data[8:8 + n - 1].decode()] = num
        if "zwlr_virtual_pointer_manager_v1" not in found: raise OSError("the compositor has no virtual pointer")
        manager = self._bind(found["zwlr_virtual_pointer_manager_v1"], "zwlr_virtual_pointer_manager_v1")
        self.id = self._new(); self._send(manager, 0, struct.pack("<II", 0, self.id))
        self._round()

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
