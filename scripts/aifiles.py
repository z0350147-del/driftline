# руки чату зі ШІ: файли, команди, екран. Усе, що виходить за межі «прочитати у вибраній теці», спершу дозволяє людина.
# «Не питати знову» діє лише в тій розмові, де його натиснули. Попередній вміст змінених і видалених файлів лягає в копію
import concurrent.futures, contextlib
import base64, difflib, fnmatch, hashlib, json, os, re, shutil, signal, stat, subprocess, tempfile, time
import aidesk, driftai, vptr

STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "driftline")
UNDO = os.path.join(STATE, "ai-undo")
BIG = 1_000_000      # більші файли не читаємо й не міняємо
PAGE = 60_000        # стільки знаків віддаємо за раз
KEEP = 200           # стільки копій бережемо
# ключі й паролі: про них питаємо окремо, навіть якщо вони лежать у вибраній теці
SECRET = (".ssh", ".gnupg", ".pki", ".password-store", ".aws", ".azure", ".kube", ".docker", ".git", ".mozilla", ".thunderbird", ".var", ".netrc", ".git-credentials", ".pgpass", ".npmrc", ".pypirc",
          ".env", ".env.*", "*.env", "id_rsa*", "id_dsa*", "id_ecdsa*", "id_ed25519*", "*.pem", "*.key", "*.p12", "*.pfx", "*.jks", "*.kdb", "*.kdbx", "*.keyring", "*.ovpn", "keyrings", "kwalletd", "wallet.dat",
          "ai-keys.json*", "ai-undo", "credentials", "credentials.*", "secrets", "secrets.*", "token", "token.json", "tokens.json", "cookies", "cookies.*", "login data*", "logins.json", "key4.db", "fish_history", ".*_history", ".claude*", "auth.json")
# профілі браузерів, месенджерів і входи в сервіси. Такі назви особливі лише там, де програми тримають свої дані
PROFILE = ("google-chrome*", "chromium", "bravesoftware", "microsoft-edge*", "vivaldi*", "opera*", "firefox*", "zen", "librewolf", "discord*", "vesktop", "telegramdesktop", "64gram*", "signal*", "slack", "element", "spotify",
           "gh", "hub", "glab-cli", "gcloud", "rclone", "1password", "bitwarden*", "keepassxc", "obs-studio", "thunderbird", "evolution", "goa-1.0")
HOLD = (".config", "share", "state", ".cache")
WAIT = 120           # довше команда не працює
NAY = "The user looked at this and declined it. Nothing was done. Do not send the same thing again or try another way around; ask what they want instead."
SKIP = ("node_modules", "__pycache__", ".cache", ".venv", "venv")
DESK = 0             # воркспейс, на якому ШІ працює своїми курсором і клавіатурою (ai.desk); 0: на екрані людини
# чому ввід на столі ШІ не пройшов: що сказати моделі
MISSED = {"off": "The user switched your workspace off. Stop and tell them.", "nowindow": "There is no window at that place of your workspace. Open a program with open_app first, or look with see_screen.",
          "x11": "That window runs through XWayland, which your own mouse and keyboard cannot reach. Tell the user.", "busy": "The user is holding a mouse button in the same program. Wait a moment and try again."}
# команди, після яких зникає сеанс, дані чи програми: про них питаємо щоразу
DANGER = re.compile(r"""(^|[\s;&|(`'"/])(poweroff|shutdown|reboot|halt|suspend|hibernate|kexec|mkfs[.\w]*|wipefs|shred|dd|fdisk|parted)\b
    |\bsystemctl\b[^;&|\n]*\b(poweroff|reboot|halt|suspend|hibernate|hybrid-sleep|soft-reboot|isolate|emergency|rescue)\b
    |\bloginctl\b[^;&|\n]*\b(terminate|kill|poweroff|reboot|suspend)|\bhyprctl\b[^;&|\n]*\bexit\b|hl\.dsp\.exit
    |\brm\s+(-\S+\s+)*-(-recursive|[a-zA-Z]*[rR])|\bfind\b[^;&|\n]*-delete|\b(pacman|yay|paru)\s+-R|\b(pkill|killall)\b|\bkill\s+-
    |\bai(Free|Risky)\b|driftline\S*/settings\.json""", re.X)      # і те, чим він дозволив би собі все сам


class No(Exception):
    """Дію не виконано; текст піде моделі."""


def secret(path):
    """Чи можуть за цією повною адресою бути ключі або паролі."""
    home = os.path.expanduser("~") + os.sep
    parts = [p.lower() for p in (path[len(home):] if path.startswith(home) else path).split(os.sep) if p]
    return any(fnmatch.fnmatchcase(p, s) for p in parts for s in SECRET) or any(a in HOLD and fnmatch.fnmatchcase(b, s) for a, b in zip(parts, parts[1:]) for s in PROFILE)


def home(): return os.path.realpath(os.path.expanduser("~"))


def wide(d): return d == "/" or (home() + "/").startswith(d + "/")   # дім і все над ним


def under(real, d): return real == d or (not wide(d) and real.startswith(d + os.sep))


def folder(path):
    """Справжня адреса вибраної теки або None, якщо таку давати не можна."""
    if not isinstance(path, str) or not os.path.isabs(path): return None
    root = os.path.realpath(path)
    return root if os.path.isdir(root) and (not wide(root) or root == home()) else None


def desk_env():
    """Оточення для програм ШІ: за цією позначкою плагін ставить їхні вікна на його стіл."""
    return dict(os.environ, DRIFTAI_DESK=str(int(time.time()))) if DESK else dict(os.environ)

class Hands(aidesk.Desk):
    def __init__(self, root, may, ask, shoot, point=lambda p: None):
        self.point, self.view = point, None
        self.grid = None      # Gemini дає координати не пікселями, а в шкалі 0–1000
        self.fresh = False      # чи бачив екран, відколи людина щось попросила
        self.shot = self.seek = None      # останній знімок і «де на ньому ось це» (сильніше, ніж вгадати координати)
        self.chats = None      # пошук чату разом із полем вводу
        self.dropped = lambda: False      # людина перебила й попросила інше
        self.root, self.base, self.ask, self.shoot = root, root or home(), ask, shoot
        may = may if isinstance(may, dict) else {}
        self.may = {k: True for k in ("edit", "delete", "move", "run", "screen", "input", "desk", "settings") if may.get(k) is True}
        self.may.update({k: [x for x in may.get(k) or [] if isinstance(x, str)] for k in ("out", "key")})
        self.seen = set()    # що вже дозволили відкрити в цій відповіді

    def gate(self, kind, path, lines, grant, **more):
        """Показуємо людині й чекаємо. True лише за чіткого «так»."""
        if grant == {kind: True} and self.may.get(kind): return True
        # на своєму столі ШІ дивиться, клацає й відкриває програми сам; команди, файли, небезпечне й чужі вікна питає, як завжди
        theirs = more.pop("theirs", False)
        if DESK and not theirs and not more.get("danger") and (kind in ("screen", "input") and grant == {kind: True} or kind == "desk" and more.get("show") in ("window", "close", "app", "link")): return True
        ok, always = self.ask(kind=more.pop("show", kind), path=path, lines=lines, grant=grant, **more)
        if ok and always:
            for k, v in grant.items(): self.may[k] = True if v is True else self.may[k] + v
        return ok

    def find(self, path, link=False):
        """Повна адреса без посилань. link: саме посилання, а не те, куди воно веде."""
        if not isinstance(path, str) or "\0" in path: raise No("Bad path.")
        if path.startswith("~"):
            if path != "~" and not path.startswith("~/"): raise No("Bad path.")
            path = home() + path[1:]
        full = os.path.normpath(os.path.join(self.base, path))
        return os.path.join(os.path.realpath(os.path.dirname(full)), os.path.basename(full)) if link and full != "/" else os.path.realpath(full)

    def show(self, real):
        if self.root and (real == self.root or real.startswith(self.root + os.sep)): return os.path.relpath(real, self.root)
        return "~" + real[len(home()):] if real == home() or real.startswith(home() + "/") else real

    def reach(self, path, link=False):
        """Адреса, яку дозволено чіпати; про чужі теки й секрети питаємо."""
        real = self.find(path, link)
        if real in self.seen: return real
        grant = {}
        if not (self.root and (real == self.root or real.startswith(self.root + os.sep))) and not any(under(real, d) for d in self.may["out"]):
            d = real if os.path.isdir(real) else os.path.dirname(real)
            grant["out"] = [real if wide(d) else d]
        if secret(real) and not any(under(real, d) for d in self.may["key"]): grant["key"] = [real]
        if grant:
            if not self.gate("open", self.show(real), [], grant, scope=", ".join(sorted({self.show(x) for v in grant.values() for x in v}))): raise No("The user did not let you open that. Do not try it another way; ask what they want instead.")
            if self.find(path, link) != real: raise No("The path changed. Try again.")
        self.seen.add(real); return real

    def list_files(self, path="."):
        top = self.reach(path or ".")
        if not os.path.isdir(top): raise No("There is no such folder.")
        out, queue = [], [(top, 0)]; own = secret(top)
        while queue:
            d, deep = queue.pop(0)
            try: names = sorted(os.scandir(d), key=lambda e: (not e.is_dir(follow_symlinks=False), e.name.lower()))
            except PermissionError:
                if d == top: raise
                continue
            for e in names:
                shut = not own and secret(e.path); mark = "  (may hold keys or passwords, the user will be asked)" if shut else ""
                if len(out) >= 300: return "\n".join(out) + "\n… more files, list a subfolder to see them"
                if e.is_dir(follow_symlinks=False):
                    out.append(self.show(e.path) + "/" + mark)
                    if deep < 2 and e.name not in SKIP and not shut: queue.append((e.path, deep + 1))
                else:
                    try: out.append(f"{self.show(e.path)}  ({e.stat(follow_symlinks=False).st_size} bytes){mark}")
                    except OSError: pass
        return "\n".join(out) or "The folder is empty."

    def read_file(self, path, from_line=1):
        lines = load(self.reach(path))[1].splitlines(keepends=True)
        if not lines: return "The file is empty."
        at = max(1, from_line); out, size = [], 0
        if at > len(lines): raise No(f"The file has only {len(lines)} lines.")
        for l in lines[at - 1:]:
            if out and size + len(l) > PAGE: break
            out.append(l[:PAGE]); size += len(l)
        end = at - 1 + len(out); text = "".join(out)
        return text if at == 1 and end == len(lines) else text + f"\n[lines {at}-{end} of {len(lines)}" + (f", continue with from_line {end + 1}]" if end < len(lines) else "]")

    def search_files(self, text, path="."):
        want = text.lower(); out = []; till = time.monotonic() + 8
        if not want.strip(): raise No("Nothing to search for.")
        top = self.reach(path or "."); own = secret(top)
        for d, dirs, files in os.walk(top):
            dirs[:] = sorted(x for x in dirs if x not in SKIP and (own or not secret(os.path.join(d, x))))
            for n in sorted(files):
                if time.monotonic() > till: return "\n".join(out) + "\n… stopped, the folder is too big; search a subfolder"
                full = os.path.join(d, n); real = os.path.realpath(full)
                # посилання назовні й секрети тихо минаємо
                if not (real == top or real.startswith(top.rstrip("/") + "/")) or (not own and (secret(full) or secret(real))): continue
                try: body = load(real)[1]
                except (No, OSError): continue
                for i, l in enumerate(body.splitlines(), 1):
                    if want in l.lower():
                        out.append(f"{self.show(full)}:{i}: {l.strip()[:200]}")
                        if len(out) >= 100: return "\n".join(out) + "\n… more matches"
        return "\n".join(out) or "Nothing found."

    def write_file(self, path, content): return self.change(path, lambda old: content)

    def edit_file(self, path, old_text, new_text):
        def make(old):
            if old is None: raise No("There is no such file. Use write_file to create it.")
            a, b = old_text, new_text
            if "\r\n" in old and "\r\n" not in a: a, b = a.replace("\n", "\r\n"), b.replace("\r\n", "\n").replace("\n", "\r\n")
            if not a: raise No("old_text is empty.")
            n = old.count(a)
            if n == 0: raise No("old_text was not found. Read the file and copy the exact text, with spaces.")
            if n > 1: raise No(f"old_text occurs {n} times. Add more lines around it so it is unique.")
            return old.replace(a, b)
        return self.change(path, make)

    def keep(self, about, before=None):
        """Місце для копії: (номер, тека)."""
        key = f"{time.time_ns()}"; box = os.path.join(UNDO, key)
        os.makedirs(UNDO, mode=0o700, exist_ok=True); os.mkdir(box, 0o700)
        for name, data in (("before", before), ("about.json", json.dumps(about).encode())):
            if data is None: continue
            with os.fdopen(os.open(os.path.join(box, name), os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "wb") as f: f.write(data)
        for old in sorted(x for x in os.listdir(UNDO) if x.isdigit())[:-KEEP]: shutil.rmtree(os.path.join(UNDO, old), True)
        return key, box

    def change(self, path, make):
        """make(старий текст або None) -> новий текст. Повертає (відповідь моделі, запис про зміну або None)."""
        real = self.reach(path)
        if os.path.isdir(real): raise No("That is a folder, not a file.")
        was = os.path.lexists(real); raw, old = load(real) if was else (b"", "")
        new = make(old if was else None)
        # рядки файлу з Windows лишаємо, як були
        if "\r\n" in old and "\n" not in old.replace("\r\n", ""): new = new.replace("\r\n", "\n").replace("\n", "\r\n")
        if any(0xD800 <= ord(c) < 0xE000 or not ord(c) for c in new): raise No("The new text has characters that cannot be saved.")
        data = new.encode()
        if len(data) > BIG: raise No("The new text is too big (over 1 MB).")
        if was and data == raw: return "The file already looks exactly like that, nothing to change.", None
        if was and not os.access(real, os.W_OK): raise No("The user has no permission to write this file.")
        lines = diff(old.replace("\r\n", "\n"), new.replace("\r\n", "\n"))
        if not any(l[0] in "+-" for l in lines): lines.append(["+", 0, "(CRLF ↔ LF)" if was else ""])
        own = real == os.path.realpath(os.path.join(aidesk.SHELL, "settings.json"))      # там і дозволи самого ШІ
        if not self.gate("edit", self.show(real), lines, {} if own else {"edit": True}, show="edit" if was else "new", **({"danger": True} if own else {})): return NAY, None
        # поки людина дивилась, файл чи тека могли змінитись
        if self.find(path) != real or os.path.lexists(real) != was or (was and load(real)[0] != raw): raise No("The file changed while the user was deciding. Read it again.")
        made = folders(real); os.makedirs(os.path.dirname(real), exist_ok=True)
        mode = stat.S_IMODE(os.stat(real).st_mode) if was else 0o644
        key, box = self.keep({"path": real, "was": was, "mode": mode, "after": sha(data), "made": made}, raw)
        try: put(real, data, mode)
        except BaseException: shutil.rmtree(box, True); raise
        return "Done, the file is saved.", {"id": key, "path": self.show(real), "kind": "edit" if was else "new"}

    def loose(self, path):
        """Файл або тека, яку можна прибрати чи перенести."""
        real = self.reach(path, True)
        if not os.path.lexists(real): raise No("There is no such file.")
        if wide(real) or self.base == real or self.base.startswith(real + os.sep) or (STATE + "/").startswith(real + "/"): raise No("This folder cannot be deleted or moved.")
        return real

    def delete_file(self, path):
        real = self.loose(path); st = os.lstat(real); lines = []
        if stat.S_ISDIR(st.st_mode):
            n = 0; size = 0
            for d, dirs, files in os.walk(real):
                for f in sorted(files) + [x for x in dirs if os.path.islink(os.path.join(d, x))]:
                    n += 1; size += os.lstat(os.path.join(d, f)).st_size
                    if n <= 500: lines.append(["-", 0, plain(os.path.relpath(os.path.join(d, f), real))])
            if n > 500: lines.append(["-", 0, f"… +{n - 500}"])
        else:
            size = st.st_size
            try: lines = diff(load(real)[1], "") if not stat.S_ISLNK(st.st_mode) else []
            except No: pass
        os.makedirs(UNDO, mode=0o700, exist_ok=True)
        if st.st_dev != os.stat(UNDO).st_dev and size > 500_000_000: raise No("It is too big to keep a copy for undo, so it was not deleted.")
        if not self.gate("delete", self.show(real), lines, {"delete": True}): return NAY, None
        if not os.path.lexists(real) or os.lstat(real).st_ino != st.st_ino: raise No("The file changed while the user was deciding.")
        key, box = self.keep({"kind": "delete", "path": real})
        try: shutil.move(real, os.path.join(box, "gone"))
        except BaseException:
            if os.path.lexists(real) and not os.path.lexists(os.path.join(box, "gone")): shutil.rmtree(box, True)
            raise
        return "Done, it is deleted. The user can still undo this.", {"id": key, "path": self.show(real), "kind": "delete"}

    def move_file(self, path, to):
        real = self.loose(path); goal = self.reach(to, True)
        if os.path.isdir(goal): goal = self.reach(os.path.join(goal, os.path.basename(real)), True)
        if goal == real: return "It is already there.", None
        if os.path.lexists(goal): raise No("There is already a file with that name.")
        if goal.startswith(real + os.sep): raise No("A folder cannot be moved into itself.")
        if not self.gate("move", self.show(real), [["-", 0, plain(self.show(real))], ["+", 0, plain(self.show(goal))]], {"move": True}): return NAY, None
        if not os.path.lexists(real) or os.path.lexists(goal) or self.find(path, True) != real: raise No("The files changed while the user was deciding.")
        made = folders(goal); key, box = self.keep({"kind": "move", "path": real, "to": goal, "made": made, "ino": os.lstat(real).st_ino})
        os.makedirs(os.path.dirname(goal), exist_ok=True)
        try: shutil.move(real, goal)
        except BaseException: shutil.rmtree(box, True); raise
        return "Done.", {"id": key, "path": self.show(real) + " → " + self.show(goal), "kind": "move"}

    def run_command(self, command):
        if not command.strip() or "\0" in command: raise No("The command is empty.")
        lines = [["$" if not i else " ", 0, plain(l)] for i, l in enumerate(command.split("\n"))]
        # небезпечне питає щоразу: grant порожній, тож «Не питати знову» на нього не діє
        risky = bool(DANGER.search(command))
        if not self.gate("run", self.show(self.base), lines, {} if risky else {"run": True}, **({"show": "run", "danger": True} if risky else {})): return NAY, None
        # ці друкують і клацають там, де людина, а не на столі ШІ
        if DESK and re.search(r"(?:^|[;&|(\n]\s*)(?:xdotool|ydotool|wtype|dotool)\b", command):
            raise No("xdotool, wtype and ydotool act on the user's screen, not on your workspace. Use open_app, click, type_text and press_keys.")
        self.still_wanted()
        env = dict(desk_env(), TERM="dumb", PAGER="cat", GIT_PAGER="cat", GIT_TERMINAL_PROMPT="0")
        with tempfile.TemporaryFile() as f:
            # окрема група: «Стоп» і довге чекання прибирають команду разом з усім, що вона запустила
            p = subprocess.Popen(["bash", "-c", command], cwd=self.base, env=env, stdin=subprocess.DEVNULL, stdout=f, stderr=subprocess.STDOUT, start_new_session=True)
            Hands.child = p; late = False
            try: p.wait(WAIT)
            except subprocess.TimeoutExpired: late = True; halt(); p.wait()
            finally: Hands.child = None
            f.seek(0, 2); size = f.tell(); f.seek(0); text = f.read(10_000)
            if size > 30_000: f.seek(size - 20_000); text += f"\n[… {size - 30_000} bytes left out …]\n".encode()
            text = (text + f.read(20_000)).decode("utf-8", "replace")
        did = {"kind": "run", "path": plain(command.split("\n")[0])[:160]}
        return (text.rstrip() + "\n" if text.strip() else "(no output)\n") + (f"[stopped: it ran longer than {WAIT} seconds. Start programs that keep running with & at the end]" if late else f"[exit code {p.returncode}]"), did

    def monitor(self, name=""):
        try: all_ = json.loads(subprocess.run(["hyprctl", "-j", "monitors"], capture_output=True, timeout=10).stdout)
        except ValueError: all_ = []
        if DESK:      # лише монітор, якому належить стіл ШІ
            d = driftai.status()
            if not d or not d["ws"]: raise No(MISSED["off"])
            name, all_ = d["monitor"], [m for m in all_ if m["name"] == d["monitor"]]
        one = next((m for m in all_ if m["name"] == name), None) or next((m for m in all_ if m.get("focused")), None)
        if not one: raise No("The screen cannot be seen right now.")
        return one, ", ".join(m["name"] for m in all_)

    def snap(self, one):
        """Знімок монітора без меню й курсора ШІ."""
        # щоб клацати по тому, що на знімку: як його точки лягають на екран
        w, h = (one["height"], one["width"]) if one.get("transform", 0) % 2 else (one["width"], one["height"])
        big = max(w, h) / one["scale"]; k = min(one["scale"], 1920 / big)
        self.point("gone"); self.shoot(True)
        try:
            self.screen_ready()
            if DESK:      # воркспейс ШІ може бути прихованим: grim такого не бачить
                try: pic = driftai.shot(str(DESK), round(w / one["scale"] * k), round(h / one["scale"] * k))
                except (OSError, subprocess.TimeoutExpired): pic = b""
            else: pic = subprocess.run(["grim", "-o", one["name"], "-s", f"{k:.4f}", "-t", "jpeg", "-q", "85", "-"], capture_output=True, timeout=10).stdout
        finally: self.shoot(False)
        if not pic: raise No("The screenshot did not work.")
        self.view = (one["name"], one["x"], one["y"], k, w / one["scale"], h / one["scale"])
        self.shot = base64.b64encode(pic).decode(); self.fresh = True
        return self.shot

    def see_screen(self, monitor=""):
        self.screen_ready()
        one, names = self.monitor(monitor)
        if not self.gate("screen", one["name"], [], {"screen": True}): return NAY, None
        about = f"This is your workspace {DESK}; only its windows are shown." if DESK else "The Driftline menu with this chat was hidden for it."
        return Picture(f"Screenshot of monitor {one['name']}. Monitors: {names}. {about}", self.snap(one)), {"kind": "screen", "path": one["name"]}

    def after(self, text):
        """Якщо дивитись уже дозволено, одразу показуємо, що вийшло: так модель не губиться."""
        if not self.may.get("screen"): return text + " Call see_screen to check what happened."
        time.sleep(0.4)
        try: return Picture(text + " This is the screen now: check that it did what you meant.", self.snap(self.monitor(self.view[0] if self.view else "")[0]))
        except No: return text + " Call see_screen to check what happened."


    # ── миша й клавіатура: кожна дія лише з дозволу ──
    def look_first(self):
        """Між проханнями людина могла перейти деінде. Якщо дивитись уже дозволено, спершу показуємо екран і нічого не робимо."""
        if self.fresh or not self.may.get("screen"): return None
        one = self.monitor()[0]
        return Picture("Nothing was done yet: the user may have moved since you last looked. This is the screen right now. Check that the right window and chat are open, then call the tool again, or click the right place first.", self.snap(one)), {"kind": "screen", "path": one["name"]}

    def still_wanted(self):
        if self.dropped(): raise No("The user interrupted and asked for something else. This was not done.")

    def screen_ready(self):
        self.still_wanted()
        if subprocess.run(["hyprctl", "locked"], capture_output=True, timeout=10).stdout.strip() == b"true": raise No("The screen is locked.")

    def active(self):
        if DESK:
            at = (driftai.status() or {}).get("window")
            w = next((c for c in aidesk.windows() if c["address"] == at), {}) if at else {}
        else: w = hypr_json("activewindow")
        if not w.get("address"): raise No("No window is focused. Ask the user to click into the right one, or click it first.")
        return w

    def click(self, x, y, what, button="left"):
        real = {"left": "left", "right": "right", "middle": "middle", "double": "left"}.get(button)
        if not real: raise No("button is left, right, middle or double.")
        # по чату чи кнопці влучає лише свіжий знімок: вікно могло переїхати, а список прокрутитись
        if self.may.get("screen"): self.snap(self.monitor(self.view[0] if self.view else "")[0])
        if not self.view: raise No("Call see_screen first: coordinates are pixels of that screenshot.")
        name, mx, my, k, w, h = self.view
        t = time.monotonic()
        spot = self.seek(self.shot, what) if self.seek else None
        took = time.monotonic() - t
        if spot is False: raise No("That is not visible on the screen right now. Look again with see_screen; scroll or open the right place first.")
        px, py = (spot[0] / 1000 * w, spot[1] / 1000 * h) if spot else (x / self.grid * w, y / self.grid * h) if self.grid else (x / k, y / k)
        if not (0 <= px < w and 0 <= py < h): raise No("That point is outside the screenshot.")
        self.screen_ready()
        # курсор ШІ стає на місце ще до питання: видно, куди саме він хоче клацнути
        self.point({"mon": name, "x": round(px), "y": round(py)})
        trace("click", what, round(px), round(py), "found" if spot else "guess", "%.1fs" % took)
        if not self.gate("input", name, [["→", 0, plain(what)[:200]], [" ", 0, f"{button} · {round(px)}, {round(py)}"]], {"input": True}, show="click"):
            self.point(False); return NAY, None
        self.shoot(True)
        try: self.screen_ready(); press(mx + px, my + py, real, 2 if button == "double" else 1)
        finally: self.shoot(False)
        return self.after("Clicked."), {"kind": "click", "path": plain(what)[:80]}

    def scroll(self, x, y, amount):
        if not self.view: raise No("Call see_screen first: coordinates are pixels of that screenshot.")
        name, mx, my, k, w, h = self.view
        px, py = (x / self.grid * w, y / self.grid * h) if self.grid else (x / k, y / k)
        if not (0 <= px < w and 0 <= py < h): raise No("That point is outside the screenshot.")
        if not amount or abs(amount) > 30: raise No("amount is from -30 to 30 wheel notches, not zero.")
        self.screen_ready()
        self.point({"mon": name, "x": round(px), "y": round(py)})
        way = "down" if amount > 0 else "up"
        if not self.gate("input", name, [["→", 0, f"{way} × {abs(amount)}"]], {"input": True}, show="scroll"):
            self.point(False); return NAY, None
        self.shoot(True)
        try:
            self.screen_ready()
            turn(mx + px, my + py, amount)
        finally: self.shoot(False)
        return self.after("Scrolled."), {"kind": "scroll", "path": way}

    def open_chat(self, name, message="", send="yes"):
        """Чат і повідомлення однією дією: без кола через модель після кожного кроку, тому швидко."""
        if not name.strip() or len(message) > 4000 or "\0" in message: raise No("Give the chat name and at most 4000 characters.")
        if not self.chats: raise No("Use see_screen and click instead.")
        self.screen_ready()
        mon = self.monitor(self.view[0] if self.view else "")[0]
        if not self.gate("screen", mon["name"], [], {"screen": True}): return NAY, None
        go = send.strip().lower() != "no"
        lines = [["→", 0, plain(name)[:200]]] + ([["+", 0, plain(l)] for l in message.split("\n")] if message else [])
        if not self.gate("input", mon["name"], lines, {"input": True}, show="type" if message else "click"): return NAY, None
        began = time.monotonic()
        def see():
            self.snap(mon); return self.shot
        def ask(shot):
            got = self.chats(shot, name); self.still_wanted()
            if got is None: raise No("The search on the screen did not answer. Use see_screen and click instead.")
            return got
        def hit(spot):
            _, mx, my, _, w, h = self.view
            px, py = spot[0] / 1000 * w, spot[1] / 1000 * h
            self.point({"mon": mon["name"], "x": round(px), "y": round(py)})
            self.shoot(True)
            try: self.screen_ready(); press(mx + px, my + py, "left", 1)
            finally: self.shoot(False)
        now = ask(see()); did = {"kind": "click", "path": plain(name)[:80]}; ready = False
        if not now["open"]:
            if not now["row"]: raise No("No chat with that name is visible in a chat list. Look with see_screen: open the messenger, scroll or search, then call this again.")
            hit(now["row"])
            if message:
                time.sleep(0.15); shot = see(); field = now["input"]
                # поки перевіряється ім'я вгорі, уже стаємо в поле вводу: саме по собі це нічого не пише
                with concurrent.futures.ThreadPoolExecutor(1) as pool:
                    later = pool.submit(self.chats, shot, name)
                    if field: hit(field)
                    now = later.result()
                self.still_wanted()
                ready = bool(field and now and now["input"] and abs(field[0] - now["input"][0]) < 60 and abs(field[1] - now["input"][1]) < 25)
        if not message:
            trace("chat", name, "%.1fs" % (time.monotonic() - began))
            return self.after("The chat is open."), did
        # чужому не пишемо: ім'я вгорі має збігтись
        if not now or not now["open"] or not now["input"]:
            trace("chat", name, "not confirmed", now and now["title"])
            return self.after("The chat was clicked, but the name at the top could not be confirmed, so nothing was typed. Check the screen."), did
        if not ready: hit(now["input"])
        self.shoot(True)
        try:
            self.screen_ready()
            if terminal(self.active()): raise No("A terminal is focused, nothing was typed.")
            with keyboard() as k:
                k.type(message, vptr.Keyboard.MODS["SHIFT"])
                if go: time.sleep(0.05); self.still_wanted(); k.press("Return", [])
        finally: self.shoot(False)
        trace("chat", name, now["title"], "sent" if go else "draft", "%.1fs" % (time.monotonic() - began))
        return ("Sent the message to «%s»." if go else "Typed the message to «%s», not sent.") % now["title"], {"kind": "type", "path": plain(name + ": " + message.split("\n")[0])[:80]}

    def into(self, lines, show, text=""):
        """Дозвіл на клавіші в активному вікні. Термінал виконує все набране, тому там потрібен і дозвіл на команди."""
        self.screen_ready()
        w = self.active(); term = terminal(w)
        risky = term and bool(DANGER.search(text))
        grant = {} if risky else {"input": True, "run": True} if term else {"input": True}
        if not self.gate("input", plain(w.get("title") or w.get("class", ""))[:80], lines, grant, show=show, **({"danger": True} if risky else {})): return None
        self.shoot(True)
        try:
            self.screen_ready()
            if self.active()["address"] != w["address"]: raise No("Another window got focus while the user was deciding. Nothing was sent.")
            yield w, term
        finally: self.shoot(False)

    def type_text(self, text):
        if not text or "\0" in text or len(text) > 4000: raise No("Give 1 to 4000 characters.")
        first = self.look_first()
        if first: return first
        done = False
        for w, term in self.into([["+" , 0, plain(l)] for l in text.split("\n")], "type", text):
            with keyboard() as k: k.type(text, 0 if term else vptr.Keyboard.MODS["SHIFT"])
            done = True
        return (self.after("Typed."), {"kind": "type", "path": plain(text.split("\n")[0])[:80]}) if done else (NAY, None)

    def press_keys(self, keys):
        first = self.look_first()
        if first: return first
        *mods, key = [k.strip() for k in keys.split("+")]
        mods = [m.upper().replace("CONTROL", "CTRL").replace("WIN", "SUPER") for m in mods]
        key = {"enter": "Return", "esc": "Escape", "backspace": "BackSpace", "del": "Delete", "pageup": "Prior", "pagedown": "Next", "space": "space"}.get(key.lower(), key if len(key) == 1 else key[:1].upper() + key[1:])
        if any(m not in ("CTRL", "SHIFT", "ALT", "SUPER") for m in mods) or not key.isascii() or not key.replace("_", "").isalnum(): raise No("Keys look like ctrl+s, alt+Left or Return.")
        done = False
        for w, term in self.into([["→", 0, plain(keys)]], "keys"):
            with keyboard() as k: k.press(key, mods)
            done = True
        return (self.after("Pressed."), {"kind": "keys", "path": plain(keys)[:80]}) if done else (NAY, None)


def trace(*what):
    """Куди клацав, щоб можна було розібратись, коли не влучає. Лише текст, без знімків; тримаємо останні рядки."""
    try:
        p = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "driftline", "ai-actions.log")
        old = open(p, encoding="utf-8").read().splitlines()[-200:] if os.path.exists(p) else []
        with open(p, "w", encoding="utf-8") as f: f.write("\n".join(old + [time.strftime("%H:%M:%S ") + " | ".join(map(str, what))]) + "\n")
        os.chmod(p, 0o600)
    except OSError: pass

def hypr_json(what):
    try: return json.loads(subprocess.run(["hyprctl", "-j", what], capture_output=True, timeout=10).stdout) or {}
    except ValueError: return {}

def dispatch(lua):
    if subprocess.run(["hyprctl", "dispatch", lua], capture_output=True, timeout=10).stdout.strip() != b"ok": raise No("Hyprland did not accept that.")

def terminal(w): return any(t in w.get("class", "").lower() for t in ("kitty", "term", "foot", "alacritty", "konsole", "ghostty", "wezterm"))

def deliver(got):
    if got != "ok": raise No(MISSED.get(got, "Your workspace did not take that input. Look with see_screen."))

class DeskKeys:
    """Клавіатура ШІ на його столі: те саме, що vptr.Keyboard, але клавіші йдуть лише у вікно того столу."""
    def type(self, text, newline_mods=0): deliver(driftai.type_text(text, newline_mods))
    def press(self, key, mods=()): deliver(driftai.press(key, mods))

@contextlib.contextmanager
def keyboard():
    if DESK:
        yield DeskKeys(); return
    try: k = vptr.Keyboard()
    except OSError: raise No("The keyboard cannot be driven on this system. Tell the user.")
    try: yield k
    finally: k.close()

def option(name, key="bool"):
    v = hypr_json_option(name).get(key)
    return v if v is not None else hypr_json_option(name).get("int")

def hypr_json_option(name):
    try: return json.loads(subprocess.run(["hyprctl", "-j", "getoption", name], capture_output=True, timeout=5).stdout) or {}
    except ValueError: return {}

def lua(code): subprocess.run(["hyprctl", "eval", code], capture_output=True, timeout=5)

@contextlib.contextmanager
def pointer(x, y):
    """Мишка в точці екрана так, щоб людина цього майже не побачила: її курсор на мить ховається й вертається на місце."""
    try: p = vptr.Pointer()
    except OSError: raise No("The mouse cannot be driven on this system. Tell the user.")
    move = lambda x, y: dispatch("hl.dsp.cursor.move({ x = %d, y = %d })" % (x, y))
    # не смикаємо курсор з-під руки: чекаємо, доки людина перестане ним водити
    was = hypr_json("cursorpos")
    for _ in range(40):
        time.sleep(0.05); now = hypr_json("cursorpos")
        if now == was: break
        was = now
    hidden, follow = option("cursor:invisible"), option("input:follow_mouse", "int")
    back = "hl.config({ cursor = { invisible = %s }, input = { follow_mouse = %d } })" % ("true" if hidden else "false", follow if follow is not None else 1)
    # запобіжник: хоч би що сталося, курсор не лишиться невидимим
    subprocess.Popen(["sh", "-c", 'sleep 4; hyprctl eval "$1"', "sh", back], start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        lua("hl.config({ cursor = { invisible = true } })")
        move(x, y); time.sleep(0.03); p.nudge(); time.sleep(0.07)      # вікно має встигнути помітити курсор
        yield p
        time.sleep(0.08)      # і обробити натиск, доки курсор ще над ним
    finally:
        # поки курсор вертається, фокус не ходить за ним: інакше набране піде у вікно під ним, а не в натиснуте
        lua("hl.config({ input = { follow_mouse = 0 } })")
        try:
            if "x" in was: move(was["x"], was["y"])
            time.sleep(0.05)
        finally:
            lua(back); p.close()

def turn(x, y, amount):
    if DESK: return deliver(driftai.hypr("driftai", "scroll", str(x), str(y), str(amount)))
    with pointer(x, y) as p: p.scroll(amount)

def press(x, y, button, times):
    if DESK: return deliver(driftai.hypr("driftai", "click", str(x), str(y), button, str(times)))
    with pointer(x, y) as p:
        for i in range(times):
            if i: time.sleep(0.09)
            p.button(button, True); time.sleep(0.05); p.button(button, False)


class Picture(str):
    """Текст для моделі разом зі знімком."""
    def __new__(cls, text, data): s = str.__new__(cls, text); s.data = data; return s


Hands.child = None


def halt():
    if Hands.child:
        try: os.killpg(Hands.child.pid, signal.SIGKILL)
        except OSError: pass


def folders(real):
    """Тек, яких ще немає на шляху до файлу."""
    made = []; d = os.path.dirname(real)
    while not os.path.isdir(d): made.append(d); d = os.path.dirname(d)
    return made


def load(real):
    """Вміст текстового файлу байтами й рядком."""
    try: st = os.stat(real)
    except FileNotFoundError: raise No("There is no such file.")
    if stat.S_ISDIR(st.st_mode): raise No("That is a folder, not a file.")
    if not stat.S_ISREG(st.st_mode): raise No("That is not a regular file.")
    if st.st_size > BIG: raise No("The file is too big (over 1 MB).")
    with open(real, "rb") as f: raw = f.read()
    if b"\0" in raw: raise No("That is not a text file.")
    try: return raw, raw.decode("utf-8")
    except UnicodeDecodeError: raise No("That is not a UTF-8 text file.")


def plain(l):
    """Рядок для показу: невидимі знаки й зміну напрямку тексту видно, щоб під ними нічого не сховалось."""
    return re.sub("[\x00-\x08\x0b-\x1f\x7f-\x9f\u00ad\u061c\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]", lambda m: f"⟨U+{ord(m[0]):04X}⟩", l).replace("\t", "    ")


def diff(old, new):
    """[знак, номер рядка, текст]; знаки: пробіл, +, -, ~ (пропуск однакового)"""
    a, b = old.split("\n"), new.split("\n")
    # порожній файл рядків не має, а кінцевий перенос нового файлу окремим рядком не показуємо
    if not old: a = []; b = b[:-1] if len(b) > 1 and not b[-1] else b
    if not new: b = []; a = a[:-1] if len(a) > 1 and not a[-1] else a
    s = 0
    while s < min(len(a), len(b)) and a[s] == b[s]: s += 1
    e = 0
    while e < min(len(a), len(b)) - s and a[-1 - e] == b[-1 - e]: e += 1
    lo = max(0, s - 2); ta = min(e, 2)
    x, y = a[lo:len(a) - e + ta], b[lo:len(b) - e + ta]
    out = []
    # зовсім великі заміни показуємо просто: усе старе, усе нове
    if len(x) * len(y) > 4_000_000: return [["-", lo + i + 1, plain(l)] for i, l in enumerate(x)] + [["+", lo + i + 1, plain(l)] for i, l in enumerate(y)]
    for n, group in enumerate(difflib.SequenceMatcher(None, x, y, False).get_grouped_opcodes(2)):
        if n: out.append(["~", 0, ""])
        for tag, i1, i2, j1, j2 in group:
            if tag == "equal": out += [[" ", lo + j + 1, plain(y[j])] for j in range(j1, j2)]
            else: out += [["-", lo + i + 1, plain(x[i])] for i in range(i1, i2)] + [["+", lo + j + 1, plain(y[j])] for j in range(j1, j2)]
    return out


def sha(raw): return hashlib.sha256(raw).hexdigest()


def put(real, raw, mode):
    fd, tmp = tempfile.mkstemp(prefix=".driftline-", dir=os.path.dirname(real))
    try:
        with os.fdopen(fd, "wb") as f: f.write(raw); f.flush(); os.fsync(f.fileno())
        os.chmod(tmp, mode); os.replace(tmp, real)
    except BaseException:
        try: os.unlink(tmp)
        except OSError: pass
        raise


def clear(made):
    for m in made:
        try: os.rmdir(m)
        except OSError: break


def undo(ids):
    """Повертає файли, як були, від останньої зміни до першої. Те, що людина міняла після ШІ, не чіпає."""
    back, kept = [], []
    for key in sorted((i for i in ids if isinstance(i, str) and i.isdigit()), key=int, reverse=True):
        box = os.path.join(UNDO, key)
        try:
            with open(os.path.join(box, "about.json")) as f: d = json.load(f)
            real = d["path"]
            if d.get("kind") in ("delete", "move"):
                src = os.path.join(box, "gone") if d["kind"] == "delete" else d["to"]
                if os.path.lexists(real) or not os.path.lexists(src): kept.append(key); continue
                os.makedirs(os.path.dirname(real), exist_ok=True); shutil.move(src, real)
                clear(d.get("made", [])); shutil.rmtree(box, True); back.append(key); continue
            with open(real, "rb") as f: now = f.read()
            if os.path.realpath(real) != real or sha(now) != d["after"]: kept.append(key); continue
            if d["was"]:
                with open(os.path.join(box, "before"), "rb") as f: put(real, f.read(), d["mode"])
            else:
                os.unlink(real)
                clear(d["made"])
            shutil.rmtree(box, True); back.append(key)
        except (OSError, ValueError, KeyError): kept.append(key)
    return back, kept


P = {"type": "string", "description": "Path inside the working folder, or a full path, or one that starts with ~"}
TOOLS = [
    ("open_chat", "The fast way in a messenger (Telegram, Discord and so on) that is on the screen: opens the chat from the chat list and, if message is given, writes it there and sends it after checking the header. Call it at once, without see_screen first. The user is asked first.", {"name": {"type": "string", "description": "The chat or person, in the base form: Олександр for «напиши Олександру» or «чат з Олександром»."}, "message": {"type": "string", "description": "Text to write. Leave out to only open the chat."}, "send": {"type": "string", "description": "no to leave the text unsent. Sends by default."}}, ["name"]),
    ("see_screen", "Take a screenshot and look at it. Use it when the user asks about what is on their screen.", {"monitor": {"type": "string", "description": "Monitor name. Leave out for the one in use."}}, []),
    ("click", "Click on the screen. x and y are pixels of the last see_screen picture. The user is asked first.", {"x": {"type": "integer", "description": "Horizontal pixel."}, "y": {"type": "integer", "description": "Vertical pixel."}, "what": {"type": "string", "description": "Exactly what to click, with its visible text and where it is, e.g. the chat named Anna in the chat list on the left. It is searched for on the picture."}, "button": {"type": "string", "description": "left (default), right, middle or double."}}, ["x", "y", "what"]),
    ("scroll", "Scroll with the mouse wheel over a point, to see more of a list or page. x and y as for click. The user is asked first.", {"x": {"type": "integer", "description": "Horizontal."}, "y": {"type": "integer", "description": "Vertical."}, "amount": {"type": "integer", "description": "Wheel notches: positive scrolls down, negative up, usually 3 to 10."}}, ["x", "y", "amount"]),
    ("type_text", "Type text into the focused window of the user, any language. The user is asked first.", {"text": {"type": "string", "description": "What to type."}}, ["text"]),
    ("press_keys", "Press a key or a shortcut in the focused window, e.g. Return, ctrl+t, alt+Left. The user is asked first.", {"keys": {"type": "string", "description": "The keys."}}, ["keys"]),
    ("run_command", f"Run a bash command in the working folder and get its output. It has no terminal, so nothing can ask for input, and it is stopped after {WAIT} seconds. To open a program that keeps running, end the command with &.", {"command": {"type": "string", "description": "The command."}}, ["command"]),
    ("list_files", "List files and subfolders, three levels deep.", {"path": {"type": "string", "description": "Folder to list. Leave out for the working folder."}}, []),
    ("read_file", "Read a text file. Long files come in parts.", {"path": P, "from_line": {"type": "integer", "description": "Line to start from, 1 by default."}}, ["path"]),
    ("search_files", "Find text in the files, ignoring case. Returns path:line: text.", {"text": {"type": "string", "description": "Text to find, not a pattern."}, "path": {"type": "string", "description": "Folder to search. Leave out for the working folder."}}, ["text"]),
    ("edit_file", "Replace one piece of an existing file. The user can undo it.", {"path": P, "old_text": {"type": "string", "description": "Exact text from the file, spaces included. It must occur once."}, "new_text": {"type": "string", "description": "Text to put in its place."}}, ["path", "old_text", "new_text"]),
    ("write_file", "Create a file, or replace a whole file. For a small change in an existing file use edit_file. The user can undo it.", {"path": P, "content": {"type": "string", "description": "The complete new text of the file."}}, ["path", "content"]),
    ("move_file", "Rename or move a file or folder. The user can undo it.", {"path": P, "to": {"type": "string", "description": "New path."}}, ["path", "to"]),
    ("delete_file", "Delete a file or folder. The user can undo it, so prefer it to rm.", {"path": P}, ["path"]),
] + aidesk.TOOLS


def tools(grid=None, chats=False):
    """Той самий список, але клац описаний у тих координатах, які розуміє модель."""
    all_ = [t for t in TOOLS if chats or t[0] != "open_chat"]      # без пошуку на знімку вона не працює
    if not grid: return all_
    def fix(t):
        if t[0] not in ("click", "scroll"): return t
        return (t[0], t[1].replace("x and y as for click.", "") + f" x and y are from 0 to {grid} across the width and height of the last see_screen picture.",
                dict(t[2], x={"type": "integer", "description": f"0 is the left edge, {grid} the right."}, y={"type": "integer", "description": f"0 is the top, {grid} the bottom."}), t[3])
    return [fix(t) for t in all_]

def schema(t): return {"type": "object", "properties": t[2], "required": t[3], "additionalProperties": False}


def run(hands, name, args):
    """(текст для моделі, чи помилка, запис про зроблене)"""
    t = next((t for t in TOOLS if t[0] == name), None)
    if not t: return "There is no such tool.", True, None
    if not isinstance(args, dict): return "The arguments are not valid JSON.", True, None
    if any(k not in args for k in t[3]) or any(k not in t[2] or type(v) is not {"string": str, "integer": int}[t[2][k]["type"]] for k, v in args.items()): return "Wrong arguments: " + json.dumps(schema(t)), True, None
    try:
        got = getattr(hands, name)(**args)
        return (got[0], False, got[1]) if isinstance(got, tuple) else (got, False, None)
    except No as e: return str(e), True, None
    except PermissionError: return "The user has no permission for that.", True, None
    except (OSError, shutil.Error, subprocess.SubprocessError) as e: return "It did not work: " + (getattr(e, "strerror", None) or "error"), True, None
