# руки чату зі ШІ: файли, команди, екран. Усе, що виходить за межі «прочитати у вибраній теці», спершу дозволяє людина.
# «Не питати знову» діє лише в тій розмові, де його натиснули. Попередній вміст змінених і видалених файлів лягає в копію
# «Автопілот» сам дозволяє екран, мишу, клавіатуру, нові файли й ті, що ШІ створив; чуже й критичне все одно питає
import base64, difflib, fnmatch, hashlib, json, os, re, shutil, signal, stat, subprocess, tempfile, time, urllib.parse
import aiinput

# програми, які відкриває open_app, і сайти, які автопілот відкриває без запитань
BROWSERS = ("firefox", "chromium")
APPS = BROWSERS + ("discord", "Telegram", "steam", "dolphin", "nautilus", "thunar")
SITES = {"wikipedia.org": None, "youtube.com": ("/", "/watch", "/results"), "google.com": ("/", "/search"), "duckduckgo.com": ("/",)}   # сайт -> дозволені шляхи (None: будь-який)

STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "driftline")
UNDO = os.path.join(STATE, "ai-undo")
MADE = os.path.join(STATE, "ai-made.json")   # файли, які створив ШІ: адреса -> відбиток вмісту
SHELL = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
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
# налаштування оболонки, що стосуються безпеки, приватності чи запуску чужого коду: дозвіл щоразу, і на автопілоті теж
GUARDED = ("autoUpdate", "lockMin", "screenMin", "sleepMin", "lockSleep", "privacy", "recMic", "notifKeep", "aiTab")
WAIT = 120           # довше команда не працює
NAY = "The user looked at this and declined it. Nothing was done. Do not send the same thing again or try another way around; ask what they want instead."
SKIP = ("node_modules", "__pycache__", ".cache", ".venv", "venv")


class No(Exception):
    """Дію не виконано; текст піде моделі."""


def secret(path):
    """Чи можуть за цією повною адресою бути ключі або паролі."""
    home = os.path.expanduser("~") + os.sep
    parts = [p.lower() for p in (path[len(home):] if path.startswith(home) else path).split(os.sep) if p]
    return any(fnmatch.fnmatchcase(p, s) for p in parts for s in SECRET) or any(a in HOLD and fnmatch.fnmatchcase(b, s) for a, b in zip(parts, parts[1:]) for s in PROFILE)


def home(): return os.path.realpath(os.path.expanduser("~"))


def wide(d): return d == "/" or (home() + "/").startswith(d + "/")   # дім і все над ним


def trusted(url):
    """Лише https на відомий сайт: без порту, логіна й несподіваних шляхів."""
    m = re.fullmatch(r"https://([a-z0-9.-]+)([/?#][^\s\\]*)?", url)
    if not m: return False
    host = m[1]; path = urllib.parse.urlsplit(url).path or "/"
    return any((host == s or host.endswith("." + s) and (p is None or host == "www." + s)) and (p is None or path in p) for s, p in SITES.items())


def under(real, d): return real == d or (not wide(d) and real.startswith(d + os.sep))


def critical(real):
    """Місця, зміни в яких ламають систему чи запускають щось самі: там дозвіл потрібен і на автопілоті."""
    if secret(real) or under(real, SHELL) or real.startswith(STATE + os.sep): return True
    if real.startswith(home() + os.sep): return any(p.startswith(".") for p in real[len(home()):].split(os.sep))
    return not under(real, os.path.realpath(tempfile.gettempdir()))


def made():
    try:
        with open(MADE) as f: d = json.load(f)
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError): return {}


def own(real):
    """Чи створив це ШІ і чи ніхто відтоді не міняв. Тека своя, коли в ній лише такі файли."""
    seen = made()
    def mine(p):
        try:
            if os.path.islink(p) or os.path.getsize(p) > BIG: return False
            with open(p, "rb") as f: return seen.get(p) == sha(f.read())
        except OSError: return False
    if os.path.islink(real) or not os.path.isdir(real): return mine(real)
    for d, dirs, files in os.walk(real):
        if not dirs and not files: return False
        if any(os.path.islink(os.path.join(d, x)) for x in dirs) or not all(mine(os.path.join(d, x)) for x in files): return False
    return True


def note(new):
    """Дописує файли до списку створених ШІ."""
    d = {p: h for p, h in made().items() if os.path.lexists(p)}; d.update(new)
    os.makedirs(STATE, mode=0o700, exist_ok=True); put(MADE, json.dumps(d).encode(), 0o600)


def folder(path):
    """Справжня адреса вибраної теки або None, якщо таку давати не можна."""
    if not isinstance(path, str) or not os.path.isabs(path): return None
    root = os.path.realpath(path)
    return root if os.path.isdir(root) and (not wide(root) or root == home()) else None


class Hands:
    def __init__(self, root, may, ask, shoot, auto=False, point=lambda p: None):
        self.root, self.base, self.ask, self.shoot = root, root or home(), ask, shoot
        self.auto, self.point = auto, point
        may = may if isinstance(may, dict) else {}
        self.may = {k: True for k in ("edit", "delete", "move", "run", "screen", "input", "settings") if may.get(k) is True}
        self.may.update({k: [x for x in may.get(k) or [] if isinstance(x, str)] for k in ("out", "key")})
        self.seen = set()    # що вже дозволили відкрити в цій відповіді
        self.eye = None      # останній знімок: за його точками клацаємо
        self.target = None   # вікно, в яке клацнули востаннє: туди й друкуємо
        self.hid = False     # меню вже сховане для миші й клавіатури

    def gate(self, kind, path, lines, grant, safe=False, **more):
        """Показуємо людині й чекаємо. True лише за чіткого «так». safe: автопілот дозволяє це сам."""
        if self.auto and safe: return True
        if grant == {kind: True} and self.may.get(kind): return True
        ok, always = self.ask(kind=more.pop("show", kind), path=path, lines=lines, grant=grant, **more)
        self.hid = False     # щоб спитати, вікно повернуло меню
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
            if not self.gate("open", self.show(real), [], grant, safe="key" not in grant, scope=", ".join(sorted({self.show(x) for v in grant.values() for x in v}))): raise No("The user did not let you open that. Do not try it another way; ask what they want instead.")
            if self.find(path, link) != real: raise No("The path changed. Try again.")
        self.seen.add(real); return real

    def config(self, *args):
        """Налаштування питаємо й міняємо в самої панелі (qml/settings/Api.qml)."""
        r = subprocess.run(["qs", "-p", SHELL, "ipc", "call", "config", *args], capture_output=True, text=True, timeout=10)
        try: got = json.loads(r.stdout)
        except ValueError: raise No("Driftline did not answer.")
        if isinstance(got, dict) and got.get("error"): raise No(got["error"])
        return got

    def get_settings(self, find=""):
        want = find.strip().lower(); out = []
        for i in self.config("describe"):
            if want and want not in (i["key"] + " " + i["title"]).lower(): continue
            line = f'{i["key"]} ({i["title"]}) = {json.dumps(i["value"], ensure_ascii=False)}'
            if i["type"] == "choice": line += "; one of " + ", ".join(json.dumps(c[0], ensure_ascii=False) + ("" if str(c[0]) == c[1] else f" ({c[1]})") for c in i["choices"])
            elif i["type"] == "number": line += f'; number {i["min"]}..{i["max"]}'
            else: line += "; " + i.get("note", "true or false" if i["type"] == "bool" else "text")
            out.append(line)
        return "\n".join(out) or "Nothing matches. Call get_settings without find."

    def set_setting(self, key, value):
        plan = self.config("check", key, value)
        if plan["same"]: return f'{plan["title"]} is already {plan["to"]}.'
        lines = [[" ", 0, plain(f'{plan["title"]}: {plan["from"]} → {plan["to"]}')]]
        guarded = key in GUARDED
        if not self.gate("settings", key, lines, {} if guarded else {"settings": True}, safe=not guarded): raise No(NAY)
        done = self.config("apply", key, value)
        return f'Changed {key} from {done["from"]} to {done["to"]}.', {"kind": "setting", "path": f'{done["title"]}: {done["to"]}'}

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
        hot = critical(real); mine = not was or own(real)
        if not self.gate("edit", self.show(real), lines, {} if self.auto and (hot or not mine) else {"edit": True}, safe=mine and not hot, show="edit" if was else "new"): return NAY, None
        # поки людина дивилась, файл чи тека могли змінитись
        if self.find(path) != real or os.path.lexists(real) != was or (was and load(real)[0] != raw): raise No("The file changed while the user was deciding. Read it again.")
        new_folders = folders(real); os.makedirs(os.path.dirname(real), exist_ok=True)
        mode = stat.S_IMODE(os.stat(real).st_mode) if was else 0o644
        key, box = self.keep({"path": real, "was": was, "mode": mode, "after": sha(data), "made": new_folders}, raw)
        try: put(real, data, mode)
        except BaseException: shutil.rmtree(box, True); raise
        if mine: note({real: sha(data)})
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
        hot = critical(real); mine = own(real)
        if not self.gate("delete", self.show(real), lines, {} if self.auto and (hot or not mine) else {"delete": True}, safe=mine and not hot): return NAY, None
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
        hot = critical(real) or critical(goal); mine = own(real)
        if not self.gate("move", self.show(real), [["-", 0, plain(self.show(real))], ["+", 0, plain(self.show(goal))]], {} if self.auto and (hot or not mine) else {"move": True}, safe=mine and not hot): return NAY, None
        if not os.path.lexists(real) or os.path.lexists(goal) or self.find(path, True) != real: raise No("The files changed while the user was deciding.")
        new_folders = folders(goal); key, box = self.keep({"kind": "move", "path": real, "to": goal, "made": new_folders, "ino": os.lstat(real).st_ino})
        os.makedirs(os.path.dirname(goal), exist_ok=True)
        try: shutil.move(real, goal)
        except BaseException: shutil.rmtree(box, True); raise
        if mine: note({goal + p[len(real):]: h for p, h in made().items() if p == real or p.startswith(real + os.sep)})
        return "Done.", {"id": key, "path": self.show(real) + " → " + self.show(goal), "kind": "move"}

    def open_app(self, app, url=""):
        """Відкрити програму зі списку без оболонки. Незнайома адреса завжди потребує дозволу."""
        if app not in APPS: raise No("app is one of: " + ", ".join(APPS) + ". For anything else use run_command.")
        if url and (app not in BROWSERS or not re.fullmatch(r"https?://[^\s\\]+", url)): raise No("url is a web address, and only for a browser.")
        known = not url or trusted(url)
        line = app + (" " + url if url else "")
        if not self.gate("run", self.show(self.base), [["$", 0, plain(line)]], {"run": True} if known and not self.auto else {}, safe=known): return NAY, None
        try: subprocess.Popen([app] + ([url] if url else []), cwd=home(), stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        except FileNotFoundError: raise No(app + " is not installed.")
        time.sleep(1.5)      # хай вікно встигне з'явитись, перш ніж на нього дивитись
        return "Opened.", {"kind": "run", "path": plain(line)[:160]}

    def run_command(self, command):
        if not command.strip() or "\0" in command: raise No("The command is empty.")
        # на автопілоті довільна команда питає щоразу, навіть після «Не питати знову»
        if not self.gate("run", self.show(self.base), [["$" if not i else " ", 0, plain(l)] for i, l in enumerate(command.split("\n"))], {} if self.auto else {"run": True}): return NAY, None
        env = dict(os.environ, TERM="dumb", PAGER="cat", GIT_PAGER="cat", GIT_TERMINAL_PROMPT="0")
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

    def see_screen(self, monitor=""):
        out = lambda *c: subprocess.run(c, capture_output=True, timeout=10).stdout
        if out("hyprctl", "locked").strip() == b"true": raise No("The screen is locked.")
        try: all_ = json.loads(out("hyprctl", "-j", "monitors"))
        except ValueError: all_ = []
        one = next((m for m in all_ if m["name"] == monitor), None) or next((m for m in all_ if m.get("focused")), None)
        if not one: raise No("The screen cannot be seen right now.")
        if not self.gate("screen", one["name"], [], {"screen": True}, safe=True): return NAY, None
        # меню закриває пів екрана, тож на мить ховається. Свій курсор на знімок теж не потрапляє
        self.point(False)
        self.shoot(True)
        try:
            if out("hyprctl", "locked").strip() == b"true": raise No("The screen is locked.")
            wide_, tall = one["width"], one["height"]
            if one.get("transform", 0) % 2: wide_, tall = tall, wide_
            zoom = min(one["scale"], 1568 / (max(wide_, tall) / one["scale"]))
            pic = out("grim", "-o", one["name"], "-s", f"{zoom:.4f}", "-t", "jpeg", "-q", "82", "-")
        finally:
            if not self.hid: self.shoot(False)
        if not pic: raise No("The screenshot did not work.")
        size = (round(wide_ / one["scale"] * zoom), round(tall / one["scale"] * zoom))
        self.eye = (one["name"], one["x"], one["y"], zoom, size)
        names = ", ".join(m["name"] for m in all_)
        return Picture(f"Screenshot of monitor {one['name']}, {size[0]}x{size[1]} pixels. Monitors: {names}. The Driftline menu with this chat was hidden for it.", base64.b64encode(pic).decode()), {"kind": "screen", "path": one["name"]}

    # ── миша й клавіатура ──
    def spot(self, x, y):
        """Точка знімка -> (монітор, точка на ньому, точка в просторі Hyprland)."""
        if not self.eye: raise No("Look at the screen with see_screen first, then give coordinates from that picture.")
        name, left, top, zoom, size = self.eye
        if not (0 <= x < size[0] and 0 <= y < size[1]): raise No(f"The point is outside the picture, which is {size[0]}x{size[1]}.")
        lx, ly = round(x / zoom), round(y / zoom)
        return name, lx, ly, left + lx, top + ly

    def hands_on(self, kind, path, what, hot):
        """Спільне для миші й клавіатури: замок, дозвіл, сховати меню."""
        if aiinput.locked(): raise No("The screen is locked.")
        hot = hot or aiinput.prompting()
        if not self.gate("input", path, [[" ", 0, plain(l)] for l in what.split("\n")], {} if hot else {"input": True}, safe=not hot, show=kind): return False
        if not self.hid: self.shoot(True); self.hid = True
        if aiinput.locked(): raise No("The screen is locked.")
        return True

    def aim(self, mon, lx, ly, press):
        self.point({"mon": mon, "x": lx, "y": ly, "press": press})
        time.sleep(0.45)     # хай людина побачить, куди летить курсор

    def screen_click(self, x, y, what, button="left", count=1, risky=False):
        if button not in aiinput.BUTTONS: raise No("button is left, right or middle.")
        if count not in (1, 2, 3): raise No("count is 1, 2 or 3.")
        mon, lx, ly, gx, gy = self.spot(x, y)
        under_ = aiinput.window_at(gx, gy)
        hot = risky or aiinput.guarded(under_, button == "middle")
        where = (under_ or {}).get("class") or mon
        if not self.hands_on("click", where, f"{what}  ({x}, {y})" + ("" if button == "left" else f", {button}") + (f" ×{count}" if count > 1 else ""), hot): return NAY, None
        self.aim(mon, lx, ly, True)
        # поки чекали, під точкою могло з'явитись інше вікно
        now = aiinput.window_at(gx, gy)
        if (now or {}).get("address") != (under_ or {}).get("address"): raise No("The window under that point changed. Look at the screen again.")
        focus = aiinput.click(gx, gy, button, count)
        self.target = (focus or {}).get("address")
        return "Clicked. Look at the screen again to see what happened.", {"kind": "click", "path": plain(what)[:80]}

    def screen_scroll(self, x, y, amount):
        mon, lx, ly, gx, gy = self.spot(x, y)
        if not amount or abs(amount) > 50: raise No("amount is from -50 to 50, not 0. Positive scrolls down.")
        under_ = aiinput.window_at(gx, gy)
        if not self.hands_on("click", (under_ or {}).get("class") or mon, f"↕ {amount}  ({x}, {y})", aiinput.guarded(under_)): return NAY, None
        self.aim(mon, lx, ly, False)
        aiinput.scroll(gx, gy, amount)
        return "Scrolled.", {"kind": "scroll", "path": mon}

    def typing(self):
        """Вікно, куди підуть клавіші."""
        w = aiinput.find(self.target) if self.target else None
        return w or aiinput.active()

    def send_keys(self, kind, text, hot, send):
        w = self.typing(); hot = hot or aiinput.guarded(w, True)
        if not self.hands_on(kind, (w or {}).get("class") or "?", text, hot): return False
        now = self.typing()
        if (now or {}).get("address") != (w or {}).get("address"): raise No("The focused window changed. Look at the screen again.")
        aiinput.keyboard((w or {}).get("address"), send)
        return True

    def screen_type(self, text, risky=False):
        if not text or len(text) > 4000 or "\0" in text: raise No("text is from 1 to 4000 characters.")
        if not self.send_keys("type", text, risky, lambda: aiinput.write(text)): return NAY, None
        return "Typed.", {"kind": "type", "path": plain(text.split("\n")[0])[:80]}

    def screen_key(self, keys, risky=False):
        mods, key = aiinput.chord(keys)
        if not self.send_keys("key", keys, risky or aiinput.loud(mods, key), lambda: aiinput.press(mods, key)): return NAY, None
        return "Pressed.", {"kind": "key", "path": plain(keys)[:40]}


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
    ("see_screen", "Take a screenshot and look at it. Use it when the user asks about what is on their screen, and before and after using the mouse.", {"monitor": {"type": "string", "description": "Monitor name. Leave out for the one in use."}}, []),
    ("screen_click", "Click with the mouse on a point of the last see_screen picture.", {"x": {"type": "integer", "description": "Pixels from the left of the picture."}, "y": {"type": "integer", "description": "Pixels from the top of the picture."}, "what": {"type": "string", "description": "What you click on, in the language of the user."}, "button": {"type": "string", "description": "left (default), right or middle."}, "count": {"type": "integer", "description": "1 (default), 2 for a double click, 3."}, "risky": {"type": "boolean", "description": "True when this sends, publishes, buys, pays, deletes, installs, changes settings or cannot be taken back."}}, ["x", "y", "what"]),
    ("screen_scroll", "Turn the mouse wheel over a point of the last see_screen picture.", {"x": {"type": "integer", "description": "Pixels from the left."}, "y": {"type": "integer", "description": "Pixels from the top."}, "amount": {"type": "integer", "description": "Wheel steps, positive is down."}}, ["x", "y", "amount"]),
    ("screen_type", "Type text into the window you clicked last, or the focused one. Never type passwords.", {"text": {"type": "string", "description": "The text."}, "risky": {"type": "boolean", "description": "True when typing this sends, deletes or changes something that cannot be taken back."}}, ["text"]),
    ("screen_key", "Press a key or a shortcut in the window you clicked last, or the focused one.", {"keys": {"type": "string", "description": "For example Return, Tab, Escape, ctrl+l, ctrl+shift+t."}, "risky": {"type": "boolean", "description": "True when this sends, deletes or cannot be taken back, such as Return in a message box."}}, ["keys"]),
    ("open_app", "Open an app, or a web page in a browser. Prefer it to run_command for this.", {"app": {"type": "string", "description": "One of: " + ", ".join(APPS) + "."}, "url": {"type": "string", "description": "Web address, only for a browser."}}, ["app"]),
    ("run_command", f"Run a bash command in the working folder and get its output. It has no terminal, so nothing can ask for input, and it is stopped after {WAIT} seconds. To open a program that keeps running, end the command with &.", {"command": {"type": "string", "description": "The command."}}, ["command"]),
    ("get_settings", "List the settings of Driftline itself (language, color theme, wallpaper, island, dock, widgets, notifications, lock screen, sounds and so on) with current and allowed values.", {"find": {"type": "string", "description": "Part of a key or title to narrow the list. Leave out for everything."}}, []),
    ("set_setting", "Change one Driftline setting. Use it instead of editing files or clicking through the settings window. Call get_settings first for the exact key and value.", {"key": {"type": "string", "description": "Key from get_settings, such as lang or theme."}, "value": {"type": "string", "description": "New value: true or false, a number, one of the listed values, or what get_settings describes."}}, ["key", "value"]),
    ("list_files", "List files and subfolders, three levels deep.", {"path": {"type": "string", "description": "Folder to list. Leave out for the working folder."}}, []),
    ("read_file", "Read a text file. Long files come in parts.", {"path": P, "from_line": {"type": "integer", "description": "Line to start from, 1 by default."}}, ["path"]),
    ("search_files", "Find text in the files, ignoring case. Returns path:line: text.", {"text": {"type": "string", "description": "Text to find, not a pattern."}, "path": {"type": "string", "description": "Folder to search. Leave out for the working folder."}}, ["text"]),
    ("edit_file", "Replace one piece of an existing file. The user can undo it.", {"path": P, "old_text": {"type": "string", "description": "Exact text from the file, spaces included. It must occur once."}, "new_text": {"type": "string", "description": "Text to put in its place."}}, ["path", "old_text", "new_text"]),
    ("write_file", "Create a file, or replace a whole file. For a small change in an existing file use edit_file. The user can undo it.", {"path": P, "content": {"type": "string", "description": "The complete new text of the file."}}, ["path", "content"]),
    ("move_file", "Rename or move a file or folder. The user can undo it.", {"path": P, "to": {"type": "string", "description": "New path."}}, ["path", "to"]),
    ("delete_file", "Delete a file or folder. The user can undo it, so prefer it to rm.", {"path": P}, ["path"]),
]


def schema(t): return {"type": "object", "properties": t[2], "required": t[3], "additionalProperties": False}


def run(hands, name, args):
    """(текст для моделі, чи помилка, запис про зроблене)"""
    t = next((t for t in TOOLS if t[0] == name), None)
    if not t: return "There is no such tool.", True, None
    if not isinstance(args, dict): return "The arguments are not valid JSON.", True, None
    if any(k not in args for k in t[3]) or any(k not in t[2] or type(v) is not {"string": str, "integer": int, "boolean": bool}[t[2][k]["type"]] for k, v in args.items()): return "Wrong arguments: " + json.dumps(schema(t)), True, None
    try:
        got = getattr(hands, name)(**args)
        return (got[0], False, got[1]) if isinstance(got, tuple) else (got, False, None)
    except (No, aiinput.Broken) as e: return str(e), True, None
    except PermissionError: return "The user has no permission for that.", True, None
    except (OSError, shutil.Error, subprocess.SubprocessError) as e: return "It did not work: " + (getattr(e, "strerror", None) or "error"), True, None
