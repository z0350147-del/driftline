#!/usr/bin/env python3
# окремий стіл для ШІ: невидимий Hyprland усередині віртуального KWin, зі своїми курсором, клавіатурою, D-Bus і профілями браузерів.
# Людина тим часом працює у себе, а цей стіл бачить лише у вікні-дзеркалі.
# aispace.py run: тримає стіл, доки не зупинять. На вхід — рядки JSON (кадр, клац, текст), на вихід — {"ready"}, {"frame"}, {"error"}
import sys
sys.dont_write_bytecode = True
import fcntl, json, os, re, select, shutil, signal, subprocess, time
import vptr

HOST = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
BASE = os.path.join(HOST, "dl-ai")      # коротка назва: шлях до сокета Hyprland обмежений 108 знаками
STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "driftline", "ai-desk")
SIZE = (1600, 900)
MARK = "DRIFTLINE_AI_SPACE"
GECKO = ("firefox", "firefox-esr", "firefox-developer-edition", "zen-browser", "zen", "librewolf", "floorp", "waterfox")
BLINK = ("chromium", "google-chrome", "google-chrome-stable", "brave", "brave-browser", "vivaldi", "vivaldi-stable", "microsoft-edge", "microsoft-edge-stable", "opera")

CONFIG = """hl.monitor({ output = "", mode = "%dx%d@30", position = "0x0", scale = 1 })
hl.config({
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0, background_color = "rgba(161a24ff)", focus_on_activate = true, disable_watchdog_warning = true },
    ecosystem = { no_update_news = true, no_donation_nag = true },
    animations = { enabled = false },
    cursor = { no_hardware_cursors = 1, inactive_timeout = 0 },
    general = { gaps_in = 4, gaps_out = 8 },
})
hl.on("hyprland.start", function() hl.exec_cmd([[sh -c 'env -0 > "$XDG_RUNTIME_DIR/env.new" && mv "$XDG_RUNTIME_DIR/env.new" "$XDG_RUNTIME_DIR/env"']]) end)
""" % SIZE

START = """env XDG_CONFIG_HOME="$1" kwin_wayland --virtual --no-lockscreen --no-global-shortcuts --width %d --height %d --socket dl-kwin &
k=$!
i=0; while [ ! -S "$XDG_RUNTIME_DIR/dl-kwin" ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i+1)); done
WAYLAND_DISPLAY=dl-kwin Hyprland -c "$2"
kill $k""" % SIZE


def say(**d): print(json.dumps(d), flush=True)


def session():
    """Стіл, що зараз працює, або None."""
    try:
        with open(os.path.join(BASE, "session.json")) as f: s = json.load(f)
        os.kill(s["pid"], 0); return s
    except (OSError, ValueError, KeyError): return None


def enter(wait=20):
    """Усе далі в цьому процесі (hyprctl, grim, мишка, програми) іде на стіл ШІ. Повертає попереднє оточення або None."""
    till = time.monotonic() + wait
    while not (s := session()):
        if time.monotonic() > till: return None
        time.sleep(0.2)
    main = dict(os.environ)
    for k in ("DISPLAY", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE", "DBUS_SESSION_BUS_ADDRESS"): os.environ.pop(k, None)
    os.environ.update(s["env"])
    return main


def members():
    """Усі процеси, запущені на столі ШІ, хоч би хто їх запустив: їх позначає змінна оточення.
    Оточення kwin_wayland прочитати не можна (він має власні права), тому такі шукаємо за сесією процесів стола."""
    want = f"{MARK}={BASE}".encode(); got = []
    try:
        with open(os.path.join(BASE, "leader")) as f: leader = int(f.read())
    except (OSError, ValueError): leader = None
    for d in os.listdir("/proc"):
        if not d.isdigit() or int(d) == os.getpid(): continue
        try:
            with open(f"/proc/{d}/stat", "rb") as f: state, _, _, sid = f.read().rsplit(b")", 1)[1].split()[:4]
            if state == b"Z": continue
            if int(sid) == leader: got.append(int(d)); continue
            with open(f"/proc/{d}/environ", "rb") as f:
                if want in f.read().split(b"\0"): got.append(int(d))
        except OSError: pass
    return got


def clean():
    for sig in (signal.SIGTERM, signal.SIGKILL):
        for pid in members():
            try: os.kill(pid, sig)
            except OSError: pass
        for _ in range(20):
            if not members(): break
            time.sleep(0.1)
    # портали монтують у теці стола свої файлові системи з файлами людини: спершу відмонтувати, інакше нічого не видаляти
    for m in mounts(): subprocess.run(["fusermount3", "-uz", m], capture_output=True)
    if not mounts(): shutil.rmtree(BASE, ignore_errors=True)


def mounts():
    try:
        with open("/proc/mounts") as f: return [p for p in (x.split()[1] for x in f) if p.startswith(BASE + "/")]
    except OSError: return [BASE]


def alone():
    """Стіл один: попередній власник спершу прибирає за собою. Замок тримається, доки живе процес."""
    f = open(os.path.join(HOST, "dl-ai.lock"), "a+")
    for i in range(100):
        try: fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB); break
        except OSError:
            f.seek(0); old = f.read().strip()
            if old.isdigit() and i in (0, 60):
                try: os.kill(int(old), signal.SIGTERM if i == 0 else signal.SIGKILL)
                except OSError: pass
            time.sleep(0.1)
    f.seek(0); f.truncate(); f.write(str(os.getpid())); f.flush()
    return f


def quoted(p): return "'" + p.replace("'", "'\\''") + "'"


def guard():
    """Перезавантажуючись, оболонка добиває нас SIGKILL, і прибрати стіл самі ми вже не встигаємо.
    Тому поруч чекає сторож: коли нас не стає (хоч як), канал закривається і він прибирає все.
    Замок лишається за ним, доки не дочистить, тож новий стіл не стартує посеред прибирання."""
    r, w = os.pipe()
    if os.fork(): os.close(r); return w
    os.setsid(); os.close(w)
    for s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP): signal.signal(s, signal.SIG_IGN)
    null = os.open(os.devnull, os.O_RDWR)
    for fd in (0, 1, 2): os.dup2(null, fd)
    try: os.read(r, 1); clean()
    finally: os._exit(0)


def browsers():
    """Браузер тримає один процес на профіль і відкрив би сторінку на столі людини, тому тут у нього окремий профіль.
    Підміняємо і команди (PATH), і ярлики меню (XDG_DATA_DIRS): у деяких записано повний шлях."""
    bin_, share = os.path.join(BASE, "bin"), os.path.join(BASE, "share", "applications")
    os.makedirs(bin_); os.makedirs(share)
    made = {}
    for name in GECKO + BLINK:
        real = shutil.which(name)
        if not real: continue
        profile = os.path.join(STATE, re.sub(r"-(stable|browser)$", "", name))
        os.makedirs(profile, mode=0o700, exist_ok=True)
        args = f"--no-remote --profile {quoted(profile)}" if name in GECKO else f"--user-data-dir={quoted(profile)} --no-first-run --ozone-platform-hint=auto"
        made[name] = os.path.join(bin_, name)
        with open(made[name], "w") as f: f.write(f"#!/bin/sh\nexec {quoted(real)} {args} \"$@\"\n")
        os.chmod(made[name], 0o755)
    for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") + ["/var/lib/flatpak/exports/share"]:
        apps = os.path.join(d, "applications")
        if not os.path.isdir(apps): continue
        for f in os.listdir(apps):
            if not f.endswith(".desktop") or os.path.exists(os.path.join(share, f)): continue
            try:
                with open(os.path.join(apps, f), encoding="utf-8") as h: text = h.read()
            except (OSError, UnicodeError): continue
            found = [m for m in re.finditer(r"(?m)^Exec=(\"[^\"]+\"|\S+)", text) if os.path.basename(m[1].strip('"')) in made]
            if not found: continue
            for m in reversed(found): text = text[:m.start(1)] + made[os.path.basename(m[1].strip('"'))] + text[m.end(1):]
            text = re.sub(r"(?m)^(DBusActivatable|TryExec)=.*\n?", "", text)
            with open(os.path.join(share, f), "w", encoding="utf-8") as h: h.write(text)
    return bin_


def env():
    e = dict(os.environ)
    for k in ("DISPLAY", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE", "DBUS_SESSION_BUS_ADDRESS", "XDG_SESSION_ID", "DESKTOP_STARTUP_ID"): e.pop(k, None)
    e.update({"XDG_RUNTIME_DIR": BASE, MARK: BASE, "XDG_CURRENT_DESKTOP": "Hyprland", "XDG_SESSION_TYPE": "wayland",
              # вкладений Hyprland не має переписати оточення сеансу людини в systemd
              "HYPRLAND_NO_SD_VARS": "1", "HYPRLAND_NO_SD_NOTIFY": "1", "HYPRLAND_NO_SD_TARGET": "1",
              # звук той самий, що й у людини
              "PIPEWIRE_RUNTIME_DIR": HOST, "PULSE_SERVER": "unix:" + os.path.join(HOST, "pulse", "native"),
              "PATH": browsers() + ":" + e.get("PATH", "/usr/bin"),
              "XDG_DATA_DIRS": os.path.join(BASE, "share") + ":" + (e.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share")})
    return e


def start():
    for need, code in (("kwin_wayland", "nokwin"), ("Hyprland", "nohypr"), ("dbus-run-session", "nodbus"), ("grim", "nogrim")):
        if not shutil.which(need): return say(error=code)
    clean()
    os.makedirs(BASE, mode=0o700)
    if os.path.isdir(os.path.join(HOST, "systemd")): os.symlink(os.path.join(HOST, "systemd"), os.path.join(BASE, "systemd"))
    kwin = os.path.join(STATE, "kwin"); os.makedirs(kwin, mode=0o700, exist_ok=True)      # KWin пише свої налаштування: не в ~/.config людини
    conf = os.path.join(BASE, "hypr.lua")
    with open(conf, "w") as f: f.write(CONFIG)
    log = open(os.path.join(STATE, "session.log"), "w")
    p = subprocess.Popen(["dbus-run-session", "--", "sh", "-c", START, "sh", kwin, conf], env=env(), stdin=subprocess.DEVNULL, stdout=log, stderr=log,
                         cwd=os.path.expanduser("~"), start_new_session=True)
    with open(os.path.join(BASE, "leader"), "w") as f: f.write(str(p.pid))
    for _ in range(200):
        if p.poll() is not None: break
        try:
            with open(os.path.join(BASE, "env"), "rb") as f: got = dict(x.split("=", 1) for x in f.read().decode(errors="replace").split("\0") if "=" in x)
        except OSError: time.sleep(0.1); continue
        keep = ("XDG_RUNTIME_DIR", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE", "DISPLAY", "DBUS_SESSION_BUS_ADDRESS", "XDG_CURRENT_DESKTOP", "XDG_SESSION_TYPE",
                "PIPEWIRE_RUNTIME_DIR", "PULSE_SERVER", "PATH", "XDG_DATA_DIRS", MARK)
        s = {"pid": os.getpid(), "env": {k: got[k] for k in keep if k in got}}
        if "HYPRLAND_INSTANCE_SIGNATURE" not in s["env"]: break
        os.environ.update(s["env"]); os.environ.pop("DISPLAY", None)
        if "DISPLAY" in s["env"]: os.environ["DISPLAY"] = s["env"]["DISPLAY"]
        for _ in range(50):
            if subprocess.run(["hyprctl", "-j", "monitors"], capture_output=True, timeout=5).stdout.strip().startswith(b"[{"): break
            time.sleep(0.1)
        with open(os.path.join(BASE, "session.new"), "w") as f: json.dump(s, f)
        os.replace(os.path.join(BASE, "session.new"), os.path.join(BASE, "session.json"))
        return p
    say(error="failed")


def at(d):
    x = min(1.0, max(0.0, float(d["x"]))) * (SIZE[0] - 1); y = min(1.0, max(0.0, float(d["y"]))) * (SIZE[1] - 1)
    subprocess.run(["hyprctl", "dispatch", "hl.dsp.cursor.move({ x = %d, y = %d })" % (x, y)], capture_output=True, timeout=5)


def do(d, n, p):
    """Один рядок від вікна-дзеркала. p — мишка стола."""
    what = d.get("do")
    if what == "frame":
        new = os.path.join(BASE, "frame.new")
        r = subprocess.run(["grim", "-c", "-t", "jpeg", "-q", "80", "-s", "0.75", new], capture_output=True, timeout=10)
        if r.returncode == 0: os.replace(new, os.path.join(BASE, "frame.jpg")); say(frame=n)
        else: say(frame=0)
    elif what in ("click", "scroll", "move"):
        at(d); p.nudge()
        if what == "click":
            b = d.get("button", "left")
            if b in vptr.BUTTONS: p.button(b, True); time.sleep(0.03); p.button(b, False)
        elif what == "scroll": p.scroll(max(-10, min(10, int(d.get("n", 0)))))
    elif what in ("text", "key"):
        k = vptr.Keyboard()
        try:
            if what == "text": k.type(str(d.get("text", ""))[:500])
            elif re.fullmatch(r"[A-Za-z0-9_]{1,24}", str(d.get("key", ""))): k.press(d["key"], [m for m in d.get("mods") or [] if m in vptr.Keyboard.MODS])
        finally: k.close()


def run():
    def quit(*a): sys.exit(0)
    for s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP): signal.signal(s, quit)
    p = lock = None
    try:
        lock = alone()
        guard()
        p = start()
        if not p: return
        # миші в невидимому сеансі немає: ця живе разом зі столом, щоб вікна завжди бачили вказівник і не губили перший клік
        try: mouse = vptr.Pointer()
        except OSError: return say(error="failed")
        say(ready=True, frame=os.path.join(BASE, "frame.jpg"))
        buf, n = b"", 0
        while p.poll() is None:
            if not select.select([0], [], [], 0.5)[0]: continue
            got = os.read(0, 65536)
            if not got: return
            *lines, buf = (buf + got).split(b"\n")
            for line in lines:
                n += 1
                try: do(json.loads(line), n, mouse)
                except (ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError): pass
        say(error="died")
    finally:
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        if lock: clean()


if __name__ == "__main__":
    if sys.argv[1:] == ["run"]: run()
    else: sys.exit("usage: aispace.py run")
