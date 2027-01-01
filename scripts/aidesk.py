# що ШІ вміє робити з робочим столом: вікна, програми, посилання, звук, музика, нагадування, сама панель.
# Усе проходить через той самий дозвіл, що й решта (Hands.gate), вид «desk»
import configparser, difflib, json, os, re, shlex, shutil, subprocess, time, urllib.parse
import aifiles as F

SHELL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QUIET = {"stdin": subprocess.DEVNULL, "stdout": subprocess.DEVNULL, "stderr": subprocess.DEVNULL}
LAT = dict(zip("абвгґдеєжзиіїйклмнопрстуфхцчшщьюяыэёъ", "a b v g g d e e zh z y i i i k l m n o p r s t u f h ts ch sh sch - yu ya y e e -".split()))


BROWSERS = ("firefox", "zen", "librewolf", "brave", "chrom", "vivaldi", "opera", "edge", "floorp", "waterfox")
# налаштування, що стосуються безпеки, приватності й самого ШІ: дозвіл щоразу
GUARDED = ("autoUpdate", "lockMin", "screenMin", "sleepMin", "lockSleep", "privacy", "recMic", "notifKeep", "aiPlace", "aiWake")
TERMINALS = ("kitty", "foot", "ghostty", "alacritty", "wezterm", "konsole", "ptyxis", "term")


def flat(t):
    """Назва без регістру, пробілів і різниці між абетками: «Телеграм» і Telegram мають зійтись."""
    return re.sub(r"[^a-z0-9]", "", "".join(LAT.get(c, c) for c in t.lower()))


def near(want, names):
    """Наскільки назва схожа на одну з даних: 0…1."""
    a = flat(want); best = 0.0
    if not a: return 0.0
    for n in names:
        b = flat(n)
        if not b: continue
        if a == b: return 1.0
        if len(a) > 2 and a in b: best = max(best, 0.95)
        elif len(b) > 3 and b in a: best = max(best, 0.85)
        else: best = max(best, difflib.SequenceMatcher(None, a, b).ratio())
    return best


def out(*c, wait=10):
    try: return subprocess.run(c, capture_output=True, text=True, timeout=wait)
    except FileNotFoundError: raise F.No(f"{c[0]} is not installed on this computer.")


def windows():
    try: l = json.loads(out(*F.CTL, "-j", "clients").stdout)
    except ValueError: l = []
    return sorted((w for w in l if w.get("mapped", True) and w.get("class")), key=lambda w: w.get("focusHistoryID", 99))


def mine(w): return not F.DESK or w["workspace"].get("id") == F.DESK


def title(w): return F.plain(f"{w['class']}: {w.get('title', '')}")[:90]


def listed(l): return "\n".join(f"- {title(w)} (workspace {w['workspace']['name']}{', focused' if w.get('focusHistoryID') == 0 else ''}{', yours' if F.DESK and mine(w) else ''})" for w in l[:40]) or "No windows are open."


def default_browser():
    """Основний браузер як (id, назви, Exec, клас вікна) або None."""
    got = out("xdg-settings", "get", "default-web-browser").stdout.strip().removesuffix(".desktop")
    return next((a for a in apps() if a[0] == got), None)


def command(exec_line, *more):
    """Exec із .desktop як список аргументів, без %u та інших підстановок."""
    return [a for a in shlex.split(exec_line) if not re.fullmatch(r"%[a-zA-Z]|@@[uf]?", a)] + list(more)


def klass(app): return app[3] or app[0].split(".")[-1]


def default_of(what):
    """Частина назви класу вікна, яке відкриє open.sh terminal | files."""
    if what == "terminal":
        return os.environ.get("TERMINAL") or next((t for t in TERMINALS if shutil.which(t)), "term")
    got = out("xdg-mime", "query", "default", "inode/directory").stdout.strip().removesuffix(".desktop")
    if got and not got.startswith("kitty"): return got.split(".")[-1]
    return next((t for t in ("dolphin", "nautilus", "thunar", "nemo", "pcmanfm") if shutil.which(t)), "")


def launch(cmd, expect=""):
    """Запустити програму; на столі ШІ спершу попереджаємо плагін, щоб вікно з'явилось там."""
    if F.DESK and expect: F.driftai.hypr("driftai", "expect", "20", expect.split()[0])
    try: subprocess.Popen(cmd, cwd=os.path.expanduser("~"), env=F.desk_env(), start_new_session=True, **QUIET)
    except OSError: raise F.No("The program did not start.")


def apps():
    """Програми з меню: [(id, назви, Exec, клас вікна)]."""
    home = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    dirs = [home] + (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") + [home + "/flatpak/exports/share", "/var/lib/flatpak/exports/share"]
    got = {}
    for d in dirs:
        base = os.path.join(d, "applications")
        for at, _, files in os.walk(base):
            for f in files:
                key = os.path.relpath(os.path.join(at, f), base).replace("/", "-")
                if not f.endswith(".desktop") or key in got: continue
                c = configparser.RawConfigParser(strict=False, interpolation=None); c.optionxform = str
                try: c.read(os.path.join(at, f), encoding="utf-8"); e = c["Desktop Entry"]
                except (configparser.Error, KeyError, OSError, UnicodeError): continue
                got[key] = None if e.get("NoDisplay", "").lower() == "true" or e.get("Hidden", "").lower() == "true" or e.get("Type", "Application") != "Application" else \
                    (key[:-8], [v for k, v in e.items() if k == "Name" or k.startswith("Name[uk") or k == "GenericName"], e.get("Exec", ""), e.get("StartupWMClass", ""))
    return [a for a in got.values() if a]


class Desk:
    def sight(self): return {w["address"]: w.get("title", "") for w in windows()}

    def arrive(self, before, only=None, wait=5.0):
        """Чекаємо, доки щось справді відкриється: нове вікно або нова назва у браузері. Тоді виводимо його наперед і даємо домалюватись."""
        if F.DESK: time.sleep(1); return True      # на його столі фокус людини не чіпаємо
        till = time.monotonic() + wait; got = None; same = 0
        while time.monotonic() < till:
            time.sleep(0.15); self.still_wanted()
            w = next((w for w in windows() if (not only or any(k in w["class"].lower() for k in only)) and before.get(w["address"]) != w.get("title", "") and (only or w["address"] not in before)), None)
            if not w: continue
            now = (w["address"], w.get("title", "")); same = same + 1 if now == got else 0; got = now
            if same >= 4: break
        if got: F.dispatch("hl.dsp.focus({ window = %s })" % json.dumps("address:" + got[0])); self.side = None
        return bool(got)

    def may_do(self, kind, path, *lines, theirs=False):
        return self.gate("desk", F.plain(path)[:90], [["→", 0, F.plain(l)[:200]] for l in lines if l], {"desk": True}, show=kind, **({"theirs": True} if theirs else {}))

    def pick(self, name, every=False):
        """Вікно за назвою; без назви те, що зараз активне. На столі ШІ лише його вікна, якщо не сказано every."""
        l = [w for w in windows() if every or mine(w)]
        if not l: raise F.No("No windows are open." if not F.DESK else "There are no windows on your workspace.")
        if not name.strip():
            at = (F.driftai.status() or {}).get("window") if F.DESK else ""
            return next((w for w in l if w["address"] == at or not at and w.get("focusHistoryID") == 0), l[0])
        kind = {"browser": BROWSERS, "brauzer": BROWSERS, "terminal": TERMINALS}.get(flat(name))
        if kind:
            some = next((w for w in l if any(k in w["class"].lower() for k in kind)), None)
            if some: return some
        # названо точно вікно людини: схоже на назву своє замість нього не беремо
        named = lambda w: flat(name) in (flat(w["class"]), flat(w["class"].split(".")[-1]))
        theirs = next((w for w in windows() if named(w) and not mine(w)), None)
        if not every and theirs and not any(map(named, l)): raise F.No(f"That window is on the user's workspace {theirs['workspace']['name']}, not yours. To use it, take it with window action=move workspace={F.DESK} (the user is asked).")
        # за рівного збігу береться те, у якому людина була останньою
        best = max(l, key=lambda w: (near(name, [w["class"], w["class"].split(".")[-1], w.get("initialTitle", "")]) + 0.001 * near(name, [w.get("title", "")]), -w.get("focusHistoryID", 99)))
        if near(name, [best["class"], best["class"].split(".")[-1], best.get("initialTitle", "")]) >= 0.7: return best
        best = max(l, key=lambda w: near(name, [w.get("title", "")]))
        if near(name, [best.get("title", "")]) >= 0.7: return best
        raise F.No("There is no window like that. Open windows, use one of these names:\n" + listed(l))

    def window(self, action, name="", workspace=""):
        """Закрити, показати, розгорнути, перенести: напряму через менеджер вікон, без пошуку хрестика на екрані."""
        action = action.strip().lower()
        acts = {"close": None, "focus": None, "list": None, "move": None, "minimize": None,
                "fullscreen": 'fullscreen({ mode = "fullscreen", action = "toggle", window = %s })', "maximize": 'fullscreen({ mode = "maximized", action = "toggle", window = %s })',
                "float": 'float({ action = "toggle", window = %s })', "center": "center({ window = %s })", "pin": "pin({ window = %s })",
                "left": 'move({ direction = "l", window = %s })', "right": 'move({ direction = "r", window = %s })', "up": 'move({ direction = "u", window = %s })', "down": 'move({ direction = "d", window = %s })'}
        if action not in acts: raise F.No("action is one of: " + ", ".join(acts))
        if action == "list":
            if not self.may_do("window", "", "list"): return F.NAY, None
            return listed(windows()), None
        every = action == "close" and name.strip().lower() in ("all", "*")
        # чуже вікно на столі ШІ можна лише забрати собі, і лише з дозволу людини
        take = bool(F.DESK) and action == "move" and workspace.strip() == str(F.DESK)
        targets = [w for w in windows() if mine(w)] if every else [self.pick(name, take)]
        if not targets: raise F.No("No windows are open.")
        if action == "move" and not re.fullmatch(r"[1-9][0-9]?|empty|[em][+-]1", workspace.strip()): raise F.No("workspace is a number from 1, empty, e+1 (next) or e-1 (previous).")
        w = targets[0]; name = title(w)
        if not self.may_do("close" if action == "close" else "window", "" if every else name, *([title(x) for x in targets] if every else [action + (" → " + workspace if action == "move" else "")]), theirs=not mine(w)): return F.NAY, None
        self.still_wanted()
        ref = json.dumps("address:" + w["address"])
        did = {"kind": "window", "path": f"{action} · {'all' if every else name}"[:90]}
        if action == "close":
            for x in targets: F.dispatch("hl.dsp.window.close({ window = %s })" % json.dumps("address:" + x["address"]))
            gone = {x["address"] for x in targets}
            for _ in range(15):
                time.sleep(0.1); left = [x for x in windows() if x["address"] in gone]
                if not left: return "Closed.", did
            return "Asked to close, but still open, probably asking about unsaved work or running programs:\n" + listed(left) + "\nTell the user, or look with see_screen. Do not force it.", did
        if action == "focus":
            if F.DESK: F.deliver(F.driftai.hypr("driftai", "focus", w["address"]))
            else: F.dispatch("hl.dsp.focus({ window = %s })" % ref)
        elif action == "move":
            to = workspace.strip(); F.dispatch("hl.dsp.window.move({ workspace = %s, follow = %s, window = %s })" % (to if to.isdigit() else json.dumps(to), "false" if F.DESK else "true", ref))
        elif action == "minimize": F.dispatch('hl.dsp.window.move({ workspace = "special:magic", follow = false, window = %s })' % ref)
        elif action in ("left", "right", "up", "down") and F.DESK:
            F.deliver(F.driftai.hypr("driftai", "step", w["address"], action[0]))
            # біля краю Hyprland може віддати вікно на сусідній монітор людини
            if any(x["address"] == w["address"] and not mine(x) for x in windows()):
                F.dispatch("hl.dsp.window.move({ workspace = %d, follow = false, window = %s })" % (F.DESK, ref))
        else: F.dispatch("hl.dsp.window." + acts[action] % ref)
        return "Done." + (" It is hidden on the special workspace; focus brings it back." if action == "minimize" and not F.DESK else ""), did

    def workspace(self, to):
        if F.DESK: raise F.No("You stay on your own workspace; which workspace is on the screen is the user's choice.")
        to = {"next": "e+1", "previous": "e-1", "prev": "e-1"}.get(to.strip().lower(), to.strip().lower())
        if not re.fullmatch(r"[1-9][0-9]?|empty|e[+-]1", to): raise F.No("to is a number, next, previous or empty.")
        if not self.may_do("window", "", "workspace " + to): return F.NAY, None
        self.still_wanted(); F.dispatch("hl.dsp.focus({ workspace = %s })" % (to if to.isdigit() else json.dumps(to)))
        return "Switched.", {"kind": "window", "path": "workspace " + to}

    def open_app(self, name, new="no"):
        """Програма з меню. Якщо її вікно вже є, просто показує його."""
        if not name.strip(): raise F.No("Which program?")
        plainly = {"browser": "browser", "brauzer": "browser", "terminal": "terminal", "files": "files", "filemanager": "files", "faily": "files", "failovyimenedzher": "files"}.get(flat(name))
        app = None
        if not plainly:
            l = apps(); score = lambda a: max(near(name, a[1]), near(name, [a[0], a[0].split(".")[-1]]))
            app = max(l, key=lambda a: (score(a), -len(a[1][0]) if a[1] else 0), default=None)
            if not app or score(app) < 0.72:
                close = sorted(l, key=lambda a: -score(a))[:12]
                raise F.No("No such program in the menu. The closest names: " + ", ".join(a[1][0] for a in close if a[1]) + ". Use one of them, or tell the user it is not installed.")
        shown = plainly or app[1][0]
        if not self.may_do("app", shown): return F.NAY, None
        self.still_wanted(); before = windows(); did = {"kind": "app", "path": F.plain(shown)[:80]}
        more = new.strip().lower() == "yes"
        if app and not more:
            have = [w for w in before if near(w["class"], [x for x in (app[0], app[0].split(".")[-1], app[3]) if x]) >= 0.85]
            if have:
                w = next((w for w in have if mine(w)), have[0])
                if not F.DESK:
                    F.dispatch("hl.dsp.focus({ window = %s })" % json.dumps("address:" + w["address"])); return self.after("It was already open, its window is in front now: " + title(w) + "."), did
                if mine(w):
                    F.deliver(F.driftai.hypr("driftai", "focus", w["address"])); return "It is already on your workspace: " + title(w), did
                # друга копія тієї самої програми здебільшого лише вискакує людині перед очі
                return (f"It is already open on the user's workspace {w['workspace']['name']} and was left there: {title(w)}. If it has to be used for the task, take it with "
                        f"window action=move name={w['class']} workspace={F.DESK} (the user is asked), or call open_app with new=yes if the program can have one more window."), None
        expect = klass(app) if app else ""
        if plainly:
            cmd = ["bash", os.path.join(SHELL, "scripts", "open.sh"), plainly]
            if F.DESK and plainly == "browser":
                app = default_browser()
                if app: cmd, expect = command(app[2], "--new-window"), klass(app)
            elif F.DESK: expect = default_of(plainly)
        else:
            run = shutil.which("gtk-launch") or shutil.which("gtk4-launch")
            cmd = [run, app[0]] if run else command(app[2])
            if F.DESK and any(b in app[0].lower() for b in BROWSERS): cmd = command(app[2], "--new-window")
        launch(cmd, expect)
        known = {w["address"] for w in before}
        for _ in range(60 if F.DESK else 40):
            time.sleep(0.1); self.still_wanted()
            w = next((w for w in windows() if w["address"] not in known), None)
            if w:
                if F.DESK: return "Opened: " + title(w) + ("" if mine(w) else f" — but it appeared on workspace {w['workspace']['name']}, not on yours."), did
                if self.may.get("screen"): self.arrive(dict.fromkeys(known, ""), wait=2.5)
                return self.after("Opened: " + title(w) + "."), did
        return "Started, but no window has appeared yet: it may still be loading or sits in the tray.", did

    def open_link(self, url):
        url = urllib.parse.quote(url.strip(), safe=":/?#[]@!$&()*+,;=%~-._")
        if not re.match(r"[a-zA-Z][a-zA-Z0-9+.-]*:", url): url = "https://" + url
        if not re.fullmatch(r"https?://[^\s\"'<>\\]+", url): raise F.No("Only web addresses that start with http or https.")
        if not self.may_do("link", url): return F.NAY, None
        self.still_wanted()
        if not F.DESK:
            before = self.sight(); subprocess.Popen(["xdg-open", url], cwd=os.path.expanduser("~"), start_new_session=True, **QUIET)
            came = self.arrive(before, BROWSERS) if self.may.get("screen") else True
            return self.after("Opened in the browser." if came else "Sent to the browser, but the page has not appeared yet: wait a little and look."), {"kind": "link", "path": F.plain(url)[:80]}
        # на столі ШІ потрібне нове вікно: вкладка у вікні людини вискочила б у неї перед очима
        app = default_browser()
        if not app: raise F.No("No default browser is set. Open one with open_app and type the address.")
        launch(command(app[2], "--new-window", url), klass(app))
        return "Opened in the browser.", {"kind": "link", "path": F.plain(url)[:80]}

    def media(self, action):
        acts = {"play": "play", "pause": "pause", "toggle": "play-pause", "next": "next", "previous": "previous", "stop": "stop", "now": ""}
        action = action.strip().lower()
        if action not in acts: raise F.No("action is one of: " + ", ".join(acts))
        if not self.may_do("media", "", action): return F.NAY, None
        if acts[action]:
            self.still_wanted(); r = out("playerctl", acts[action])
            if r.returncode: raise F.No("Nothing is playing. Open a player or a page with music first.")
            time.sleep(0.3)
        r = out("playerctl", "metadata", "--format", "{{status}}: {{artist}} - {{title}}")
        return (r.stdout.strip() or "Nothing is playing."), ({"kind": "media", "path": action} if acts[action] else None)

    def volume(self, change, what="sound"):
        dev = {"sound": "@DEFAULT_AUDIO_SINK@", "microphone": "@DEFAULT_AUDIO_SOURCE@"}.get(what.strip().lower())
        m = re.fullmatch(r"([+-]?)(\d{1,3})%?", change.strip()); c = change.strip().lower()
        if not dev or not (m or c in ("mute", "unmute", "get")): raise F.No("change is a percent like 40, +10 or -10, or mute, unmute, get; what is sound or microphone.")
        if not self.may_do("sound", "", f"{what} {c}"): return F.NAY, None
        self.still_wanted()
        if m: out("wpctl", "set-volume", "-l", "1", dev, f"{min(100, int(m[2]))}%{m[1]}"); 
        elif c != "get": out("wpctl", "set-mute", dev, "1" if c == "mute" else "0")
        return out("wpctl", "get-volume", dev).stdout.strip() or "Done.", (None if c == "get" else {"kind": "sound", "path": f"{what} {c}"})

    def brightness(self, percent):
        if not 1 <= percent <= 100: raise F.No("percent is from 1 to 100.")
        if not self.may_do("sound", "", f"brightness {percent}%"): return F.NAY, None
        r = out("brightnessctl", "-c", "backlight", "set", f"{percent}%")
        if r.returncode: raise F.No("This monitor's brightness cannot be changed from here.")
        return "Done.", {"kind": "sound", "path": f"brightness {percent}%"}

    def driftline(self, action, minutes=0):
        """Частини самої панелі, ті самі, що й на гарячих клавішах."""
        acts = {"launcher": ("launcher", "toggle"), "emoji": ("launcher", "emoji"), "clipboard": ("clipboard", "toggle"), "wallpapers": ("wallpapers", "toggle"), "settings": ("settings", "toggle"),
                "calendar": ("menu", "open", "1"), "weather": ("menu", "open", "2"), "notifications": ("menu", "open", "3"), "notes": ("menu", "open", "8"), "music": ("music", "toggle"), "tray": ("tray", "toggle"),
                "screenshot": ("tools", "shotFull"), "screenshot_area": ("tools", "shot"), "record": ("tools", "record"), "text_from_screen": ("tools", "ocr"), "color_picker": ("tools", "color"),
                "lock": ("lock", "lock"), "timer": ("island", "timer", str(minutes))}
        action = action.strip().lower()
        if action not in acts: raise F.No("action is one of: " + ", ".join(acts))
        if action == "timer" and not 1 <= minutes <= 600: raise F.No("minutes is from 1 to 600.")
        if not self.may_do("panel", "", action + (f" {minutes} min" if action == "timer" else "")): return F.NAY, None
        self.still_wanted(); r = out("qs", "-p", SHELL, "ipc", "call", *acts[action])
        if r.returncode: raise F.No("The panel did not answer.")
        return "Done.", {"kind": "panel", "path": action}

    def config(self, *args):
        """Налаштування показує й міняє сама панель (qml/settings/Api.qml)."""
        try: got = json.loads(out("qs", "-p", SHELL, "ipc", "call", "config", *args).stdout)
        except ValueError: raise F.No("The panel did not answer.")
        if isinstance(got, dict) and got.get("error"): raise F.No(got["error"])
        return got

    def get_settings(self, find=""):
        want = find.strip().lower(); all_ = []; some = []
        for i in self.config("describe"):
            line = f'{i["key"]} ({i["title"]}) = {json.dumps(i["value"], ensure_ascii=False)}'
            if i["type"] == "choice": line += "; one of " + ", ".join(json.dumps(c[0], ensure_ascii=False) + ("" if str(c[0]) == c[1] else f" ({c[1]})") for c in i["choices"])
            elif i["type"] == "number": line += f'; number {i["min"]}..{i["max"]}'
            else: line += "; " + i.get("note", "true or false" if i["type"] == "bool" else "text")
            all_.append(f'{i["key"]} ({i["title"]})')
            if want and want in line.lower(): some.append(line)
        return "\n".join(some) if some else ("Nothing matches that. " if want else "") + "All settings; call again with find to see the values: " + ", ".join(all_)

    def set_setting(self, key, value):
        # пробіл попереду: без нього qs розбирає значення, що починається з дужки, як список
        plan = self.config("check", key, " " + value)
        if plan["same"]: return f'{plan["title"]} is already {plan["to"]}.', None
        hot = key in GUARDED
        if not self.gate("settings", "", [["→", 0, F.plain(f'{plan["title"]}: {plan["from"]} → {plan["to"]}')]], {} if hot else {"settings": True}, **({"danger": True} if hot else {})): return F.NAY, None
        self.still_wanted(); done = self.config("apply", key, " " + value)
        return f'Changed {key} from {done["from"]} to {done["to"]}.', {"kind": "setting", "path": F.plain(f'{done["title"]}: {done["to"]}')[:90]}

    def remind(self, text, minutes):
        if not text.strip() or not 1 <= minutes <= 10080: raise F.No("Give the text and from 1 to 10080 minutes.")
        if not self.may_do("remind", "", f"{minutes} min: {text}"): return F.NAY, None
        r = out("systemd-run", "--user", "--collect", f"--on-active={minutes}m", "--timer-property=AccuracySec=1s", "--", "notify-send", "-a", "Driftline", "--", "⏰", text[:300])
        if r.returncode: raise F.No("The reminder could not be set.")
        return f"Set. A notification comes in {minutes} minutes, unless the computer is off by then.", {"kind": "remind", "path": F.plain(f"{minutes} min: {text}")[:80]}

    def copy_text(self, text):
        if not text or len(text) > 100_000: raise F.No("Nothing to copy, or too much.")
        if not self.may_do("copy", "", *text.split("\n")[:20]): return F.NAY, None
        subprocess.run(["wl-copy"], input=text.encode(), timeout=5, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return "Copied to the clipboard.", {"kind": "copy", "path": F.plain(text.split("\n")[0])[:80]}

    def computer_info(self):
        if not self.may_do("info", "", "CPU, RAM, disk, battery, network"): return F.NAY, None
        got = [time.strftime("Time: %A, %d %B %Y, %H:%M")]
        mem = {l.split(":")[0]: int(l.split()[1]) for l in open("/proc/meminfo") if ":" in l}
        got.append("Memory: %.1f of %.1f GB used" % ((mem["MemTotal"] - mem["MemAvailable"]) / 1048576, mem["MemTotal"] / 1048576))
        got.append("Load: %s on %d cores; uptime %.1f h" % (open("/proc/loadavg").read().split()[0], os.cpu_count(), float(open("/proc/uptime").read().split()[0]) / 3600))
        d = shutil.disk_usage(os.path.expanduser("~")); got.append("Home disk: %.0f of %.0f GB free" % (d.free / 1e9, d.total / 1e9))
        try:
            for b in os.listdir("/sys/class/power_supply"):
                p = f"/sys/class/power_supply/{b}/"
                if b.startswith("BAT"): got.append(f"Battery: {open(p + 'capacity').read().strip()}%, {open(p + 'status').read().strip()}")
        except OSError: pass
        top = out("ps", "axo", "comm,rss", "--sort=-rss", "--no-headers").stdout.splitlines()[:5]
        got.append("Most memory: " + ", ".join("%s %d MB" % (l.rsplit(None, 1)[0].strip(), int(l.rsplit(None, 1)[1]) / 1024) for l in top))
        return "\n".join(got), None

    def wait(self, seconds):
        """Дати сторінці чи програмі завантажитись."""
        for _ in range(max(1, min(10, seconds)) * 10): time.sleep(0.1); self.still_wanted()
        return "Waited."


S = lambda t: {"type": "string", "description": t}
N = lambda t: {"type": "integer", "description": t}
TOOLS = [
    ("window", "Close, show or arrange windows, at once and without the mouse. Always use this to close a window or program, never a click on its cross or a shortcut.", {"action": S("close, focus, list, fullscreen, maximize, minimize, float, center, pin, move (to a workspace), left, right, up or down. fullscreen, maximize, float and pin switch on and off."), "name": S("Program or window title, e.g. Telegram. Leave out for the window in use. With close, all closes every window."), "workspace": S("For move: a number, empty, e+1 or e-1.")}, ["action"]),
    ("workspace", "Go to another workspace (virtual desktop).", {"to": S("A number, next, previous or empty.")}, ["to"]),
    ("open_app", "Start a program from the menu, or bring its window to the front if it is open. Better than run_command for this.", {"name": S("Its real name, e.g. Telegram, Steam, Firefox; or browser, terminal, files."), "new": S("yes to open one more window.")}, ["name"]),
    ("open_link", "Open a web page in the browser. To search, open the search address, e.g. https://www.google.com/search?q=… or https://www.youtube.com/results?search_query=…", {"url": S("The address.")}, ["url"]),
    ("media", "Control the music or video that is playing.", {"action": S("play, pause, toggle, next, previous, stop, or now to learn what is playing.")}, ["action"]),
    ("volume", "Change or read the volume of the sound or the microphone.", {"change": S("A percent like 40, +10 or -10; mute, unmute or get."), "what": S("sound (default) or microphone.")}, ["change"]),
    ("brightness", "Set the brightness of a laptop screen.", {"percent": N("From 1 to 100.")}, ["percent"]),
    ("driftline", "Use a part of the Driftline panel.", {"action": S("launcher, emoji, clipboard, wallpapers, settings, calendar, weather, notifications, notes, music, tray, screenshot, screenshot_area, record, text_from_screen, color_picker, lock (the screen) or timer."), "minutes": N("For timer.")}, ["action"]),
    ("get_settings", "Find settings of the Driftline panel itself (language, theme, wallpaper, island, dock, widgets, notifications, lock screen, sounds and so on) with current and allowed values.", {"find": S("Part of a key or title, in the language of the panel or English key. Leave out to list all names.")}, []),
    ("set_setting", "Change one Driftline setting. Use it instead of the settings window or editing files. Call get_settings first for the exact key and value.", {"key": S("Key from get_settings, such as lang or theme."), "value": S("true or false, a number, or one of the listed values.")}, ["key", "value"]),
    ("remind", "Remind the user with a notification later.", {"text": S("What to remind about."), "minutes": N("In how many minutes.")}, ["text", "minutes"]),
    ("copy_text", "Put text into the clipboard for the user.", {"text": S("The text.")}, ["text"]),
    ("computer_info", "Time, memory, load, disk, battery and the heaviest programs.", {}, []),
    ("wait", "Wait for a page or program to load.", {"seconds": N("From 1 to 10.")}, ["seconds"]),
]
