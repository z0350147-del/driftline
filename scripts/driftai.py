#!/usr/bin/env python3
"""Стіл ШІ: справжній воркспейс Hyprland, на якому ШІ має власні курсор і клавіатуру (плагін driftai.cpp).
Тут: зібрати й завантажити плагін під цю версію Hyprland, друкувати й клацати, знімати прихований стіл.
driftai.py on N | off | status"""
import array, contextlib, fcntl, hashlib, json, os, shutil, socket, struct, subprocess, sys, tempfile, time
sys.dont_write_bytecode = True
import vptr

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "driftai.cpp")
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "driftline")
LOADED = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "driftai-plugin")   # який файл зараз у Hyprland
CHUNK = 48      # стільки натискань плагін бере за раз (і не більше 64)


class Fail(OSError):
    def __init__(self, code): super().__init__(code); self.code = code


def hypr(*args, timeout=10):
    try: return subprocess.run(["hyprctl", *args], capture_output=True, text=True, timeout=timeout).stdout.strip()
    except (OSError, subprocess.TimeoutExpired): return ""


def status():
    """Що каже плагін; None, якщо його немає."""
    try: d = json.loads(hypr("driftai", "status"))
    except ValueError: return None
    return d if isinstance(d, dict) and "ws" in d else None


def build():
    try: commit = json.loads(hypr("-j", "version"))["commit"]
    except (ValueError, KeyError): raise Fail("nohypr")
    with open(SRC, "rb") as f: key = hashlib.sha1(f.read() + commit.encode()).hexdigest()[:16]
    so = os.path.join(CACHE, f"driftai-{key}.so")
    if os.path.exists(so): return so
    if not shutil.which("g++") or not shutil.which("pkg-config"): raise Fail("nogcc")
    flags = subprocess.run(["pkg-config", "--cflags", "hyprland", "pixman-1", "libdrm"], capture_output=True, text=True)
    if flags.returncode: raise Fail("noheaders")
    os.makedirs(CACHE, exist_ok=True)
    r = subprocess.run(["g++", "-shared", "-fPIC", "-std=c++2b", "-O1", *flags.stdout.split(), SRC, "-o", so + ".tmp"], capture_output=True, text=True, timeout=300)
    if r.returncode:
        sys.stderr.write(r.stderr[-4000:]); raise Fail("build")
    os.replace(so + ".tmp", so)
    for old in os.listdir(CACHE):
        if old.startswith("driftai-") and old.endswith(".so") and os.path.join(CACHE, old) != so: os.unlink(os.path.join(CACHE, old))
    return so


def loaded():
    try:
        with open(LOADED) as f: return f.read().strip()
    except OSError: return ""


def unload():
    path = loaded()
    if path: hypr("plugin", "unload", path)
    try: os.unlink(LOADED)
    except OSError: pass


@contextlib.contextmanager
def alone():
    """Вікно вибору й сама розмова можуть вмикати стіл водночас: по черзі."""
    os.makedirs(CACHE, exist_ok=True)
    with open(os.path.join(CACHE, "driftai.lock"), "w") as f:
        fcntl.flock(f, fcntl.LOCK_EX); yield


def on(ws):
    with alone():
        so = build()
        if status() is None or loaded() != so:
            unload()
            with open(LOADED, "w") as f: f.write(so)
            got = hypr("plugin", "load", so, timeout=60)
            if got != "ok" or status() is None:
                sys.stderr.write(got + "\n"); unload(); raise Fail("load")
        if hypr("driftai", "start", str(int(ws))) != "ok": raise Fail("start")


def off():
    # вимкнений стіл не лишає в Hyprland нічого: ні перехоплень, ні таймера
    with alone():
        if status() is not None: hypr("driftai", "stop")
        unload()


def keys(syms, strokes):
    """Натиснути клавіші у вікні на столі ШІ. syms — символи своєї розкладки, strokes — пари (модифікатори, номер символу)."""
    d = os.environ.get("XDG_RUNTIME_DIR")
    with tempfile.NamedTemporaryFile(dir=d) as km, tempfile.NamedTemporaryFile("w", dir=d) as f:
        km.write(vptr.keymap(syms)); km.flush()
        f.write(km.name + "\n" + "".join(f"{mods} {i + 1}\n" for mods, i in strokes)); f.flush()
        return hypr("driftai", "keys", f.name)


def type_text(text, newline_mods=0):
    special = {"\n": "Return", "\t": "Tab"}
    chars = list(text.replace("\r", ""))
    while chars:
        part, chars = chars[:CHUNK], chars[CHUNK:]
        seen = list(dict.fromkeys(part))
        got = keys([special.get(c, f"U{ord(c):04X}") for c in seen], [(newline_mods if c == "\n" else 0, seen.index(c)) for c in part])
        if got != "ok": return got
        time.sleep(0.03)
    return "ok"


def press(key, mods=()):
    return keys([key.lower() if len(key) == 1 else key], [(sum(vptr.Keyboard.MODS[m] for m in mods), 0)])


class Screen(vptr.Wayland):
    """Знімок воркспейсу, навіть невидимого: Hyprland малює його в нашу пам'ять (ext-image-copy-capture)."""
    def bind(self, iface):
        if iface not in self.found: raise Fail("nocapture")
        return self._bind(self.found[iface], iface)

    def heard(self):
        """Усе, що композитор устиг сказати."""
        i = self._new(); self._send(1, 0, struct.pack("<I", i))
        return list(self._events(i))

    def grab(self, name):
        """(ширина, висота, точки BGRX) воркспейсу з такою назвою."""
        manager = self.bind("ext_workspace_manager_v1")
        handles, found = [], None
        for obj, op, data in self.heard():
            if obj == manager and op == 1: handles.append(struct.unpack_from("<I", data)[0])
            elif obj in handles and op == 1 and data[4:4 + struct.unpack_from("<I", data)[0] - 1].decode() == name: found = obj
        if found is None: raise Fail("noworkspace")
        maker, copier, shm = self.bind("hyprland_workspace_image_capture_source_manager_v1"), self.bind("ext_image_copy_capture_manager_v1"), self.bind("wl_shm")
        source, session = self._new(), self._new()
        self._send(maker, 0, struct.pack("<III", source, found, 0))      # 0: лише вікна — те, по чому ШІ може клацати
        self._send(copier, 0, struct.pack("<III", session, source, 0))
        size, formats, done = None, [], False
        for _ in range(100):
            for obj, op, data in self.heard():
                if obj != session: continue
                if op == 0: size = struct.unpack_from("<II", data)
                elif op == 1: formats.append(struct.unpack_from("<I", data)[0])
                elif op == 4: done = True
                elif op == 5: raise Fail("capture")
            if done: break
            time.sleep(0.02)
        fmt = next((f for f in (1, 0) if f in formats), None)      # XRGB8888 або ARGB8888
        if not done or not size or fmt is None: raise Fail("capture")
        w, h = size; n = w * h * 4
        fd = os.memfd_create("driftai")
        try:
            os.ftruncate(fd, n)
            pool, buf, frame = self._new(), self._new(), self._new()
            self.s.sendmsg([struct.pack("<IIII", shm, 16 << 16, pool, n)], [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [fd]))])
            self._send(pool, 0, struct.pack("<IiiiiI", buf, 0, w, h, w * 4, fmt))
            self._send(session, 0, struct.pack("<I", frame))
            self._send(frame, 1, struct.pack("<I", buf)); self._send(frame, 2, struct.pack("<iiii", 0, 0, w, h)); self._send(frame, 3)
            for _ in range(150):
                for obj, op, _d in self.heard():
                    if obj == frame and op == 3: return w, h, os.pread(fd, n, 0)
                    if obj == frame and op == 4: raise Fail("capture")
                time.sleep(0.02)
            raise Fail("capture")
        finally: os.close(fd)


def shot(name, width, height):
    """JPEG воркспейсу потрібного розміру."""
    screen = Screen()
    try: w, h, pixels = screen.grab(name)
    finally: screen.s.close()
    r = subprocess.run(["magick", "-size", f"{w}x{h}", "-depth", "8", "bgra:-", "-alpha", "off", "-resize", f"{width}x{height}!", "-quality", "85", "jpg:-"],
                       input=pixels, capture_output=True, timeout=20)
    if r.returncode or not r.stdout: raise Fail("capture")
    return r.stdout


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "status"
    try:
        if what == "on": on(sys.argv[2])
        elif what == "off": off()
        d = status()
        print(json.dumps({"ws": int(d["ws"]) if d and d["ws"] and d["ws"].isdigit() else 0}))
    except Fail as e: print(json.dumps({"error": e.code}))
    except (OSError, ValueError, IndexError, subprocess.TimeoutExpired) as e:
        sys.stderr.write(f"{e}\n"); print(json.dumps({"error": "failed"}))
