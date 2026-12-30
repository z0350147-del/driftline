#!/usr/bin/env python3
# хто тримає камеру: рядок із назвами програм через кому, порожній рядок: ніхто.
# Чекає на події ядра (inotify), тож між ними не працює зовсім
import ctypes, glob, os, select, struct, time
libc = ctypes.CDLL(None, use_errno=True)
OPEN, CLOSE, CREATE = 0x20, 0x18, 0x100
fd = libc.inotify_init1(os.O_NONBLOCK)
home = libc.inotify_add_watch(fd, b"/dev", CREATE)
def watch():
    for d in glob.glob("/dev/video*"): libc.inotify_add_watch(fd, d.encode(), OPEN | CLOSE)
def users():
    names = set()
    for p in glob.glob("/proc/[0-9]*"):
        try:
            if any(os.readlink(e.path).startswith("/dev/video") for e in os.scandir(p + "/fd")):
                names.add(open(p + "/comm").read().strip())
        except OSError: pass
    return ",".join(sorted(names - {"wireplumber"}))
watch(); was = None; net = 1; seen = 0
while True:
    # інші програми раз на кілька секунд лише торкаються камери (відкрив і закрив): заради цього процеси не перебираємо.
    # Ядро зливає однакові події, тож рахунку віримо не довше 20 секунд
    if net or was or time.monotonic() - seen > 20:
        now = users(); seen = time.monotonic()
        if now != was: print(now, flush=True); was = now
    select.select([fd], [], []); net = 0
    # програми відкривають камеру кілька разів поспіль: чекаємо, поки вляжеться
    while select.select([fd], [], [], 0.35)[0]:
        data = os.read(fd, 65536); i = 0
        while i < len(data):
            wd, mask, _, n = struct.unpack_from("iIII", data, i); i += 16 + n
            if wd == home: watch(); net += 1
            elif mask & OPEN: net += 1
            elif mask & CLOSE: net -= 1
