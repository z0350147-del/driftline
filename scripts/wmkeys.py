#!/usr/bin/env python3
"""Клавіші, автозапуск, колір рамки й розкладки для менеджерів вікон, які не читають driftline.lua. Список клавіш той самий: береться з нього.
  wmkeys.py setup niri|sway|driftwm|labwc|wayfire    під'єднати оболонку до конфігу (старий файл лишається поруч)
  wmkeys.py drop …     прибрати все своє     wmkeys.py has …    чи вже під'єднано     wmkeys.py write …    оновити згенероване"""
import base64, glob, json, os, re, shutil, subprocess, sys

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONF = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
MASK = {"shift": 1, "ctrl": 4, "control": 4, "alt": 8, "mod1": 8, "super": 64, "mod": 64, "mod4": 64, "win": 64, "logo": 64}
ARROWS = {"left": "left", "right": "right", "up": "up", "down": "down"}
at = lambda *p: os.path.join(HOME, *p)


def text(p):
    try: return open(p, encoding="utf-8").read()
    except OSError: return ""
def load(p, other):
    try: return json.loads(text(at(p)))
    except ValueError: return other
def save(p, t):
    if text(p) == t: return False
    p = os.path.realpath(p); os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p + ".new", "w", encoding="utf-8") as f: f.write(t)
    if os.path.exists(p): shutil.copymode(p, p + ".new")
    os.replace(p + ".new", p); return True


# ── що має бути на клавішах ──
def full():
    t = text(at("base.lua")); return "true" in t if t else not os.path.exists(at("settings.json"))

def split(combo): p = [x.strip() for x in combo.split(" + ")]; return frozenset(x.lower() for x in p[:-1]), p[-1]

def plan():
    """[(комбінація, дія, чим, прапорці)], пізніше сильніше. Порядок як у driftline.lua."""
    lua = text(at("driftline.lua")); ipc = f"qs -p {HOME} ipc call "; go = f"bash {HOME}/scripts/open.sh "; l = []
    add = lambda c, kind, what="", flags="": l.append((c, kind, what, flags))
    if full():
        for c, k, w in (("Q", "app", go + "terminal"), ("E", "app", go + "files"), ("F", "app", go + "browser"), ("R", "run", ipc + "launcher toggle"), ("C", "close", ""), ("V", "float", ""), ("J", "split", ""), ("S", "stash", ""), ("M", "exit", ""),
                        ("SHIFT + S", "run", 'area=$(slurp) && grim -g "$area" - | wl-copy -t image/png'), ("mouse_down", "next", ""), ("mouse_up", "prev", ""), ("ALT + Q", "close", ""), ("ALT + CTRL + F", "full", ""), ("ALT + SHIFT + F", "float", ""),
                        ("ALT + RETURN", "app", go + "terminal"), ("ALT + E", "app", go + "files"), ("ALT + F", "app", go + "browser")): add("SUPER + " + c, k, w)
        for i in range(1, 11): add(f"SUPER + {i % 10}", "space", i); add(f"SUPER + SHIFT + {i % 10}", "send", i)
        for d in ARROWS:
            D = d.capitalize(); add("SUPER + " + D, "focus", d); add("SUPER + ALT + " + D, "focus", d); add("SUPER + ALT + SHIFT + " + D, "resize", d, "repeat"); add("SUPER + ALT + CTRL + " + D, "move", d)
        for c, w in (("SUPER + ALT + SPACE", "toggle"), ("XF86AudioPlay", "toggle"), ("XF86AudioPause", "toggle"), ("XF86AudioNext", "next"), ("XF86AudioPrev", "prev")): add(c, "run", ipc + "player " + w, "locked")
    block = re.search(r"for key, call in pairs\(\{(.*?)\}\)", lua, re.S)
    for k, w in re.findall(r'(\w) = "([^"]+)"', block[1] if block else ""): add("SUPER + ALT + " + k, "run", ipc + w)
    add("SUPER + SPACE", "run", ipc + "launcher toggle"); add("SUPER + SHIFT + W", "run", ipc + "wallpapers toggle")
    for c, w, f in (("RaiseVolume", "set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", "repeat "), ("LowerVolume", "set-volume @DEFAULT_AUDIO_SINK@ 5%-", "repeat "), ("Mute", "set-mute @DEFAULT_AUDIO_SINK@ toggle", ""), ("MicMute", "set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "")): add("XF86Audio" + c, "run", "wpctl " + w, f + "locked")
    add("XF86MonBrightnessUp", "run", ipc + "tools brighter 10", "repeat locked"); add("XF86MonBrightnessDown", "run", ipc + "tools brighter -10", "repeat locked"); add("XF86PowerOff", "run", ipc + "power toggle")
    add("SHIFT + Print", "run", ipc + "tools video"); add("SUPER + SHIFT + Print", "run", ipc + "tools shotFull", "locked")
    for i in range(1, 11): add(f"SUPER + ALT + {i % 10}", "space", i); add(f"SUPER + ALT + SHIFT + {i % 10}", "send", i)
    mine = load("keys.json", {}); block = re.search(r"local built = \{(.*?)\n\}", lua, re.S)
    built = re.findall(r'\{ "(\w+)", "([^"]+)", "([^"]+)"(, \{[^}]*locked[^}]*\})? \}', block[1] if block else "")
    for n, c, w, f in built:
        if n not in mine: add(c, "run", ipc + w, "locked" if f else "")
    for n, c, w, f in built:
        if mine.get(n): add(mine[n], "run", ipc + w, "locked" if f else "")
    slack = os.path.expanduser("~/.local/bin/driftline-slack")
    if os.path.exists(slack): add("SUPER + E", "app", slack)
    for c in load("off.json", []): add(c, "none")
    for i in load("binds.json", []): add(i["keys"], "app", i["cmd"])
    out = {}
    for x in l:
        mods, key = split(x[0]); k = (mods, key.lower()); out.pop(k, None); out[k] = (mods, key, *x[1:])
    return list(out.values())


def colours():
    c = re.findall(r"rgba\((\w{6})\w\w\)", text(at("colors.lua"))); return c[:2] if len(c) > 1 else ["33ccff", "00ff99"]
def board():
    t = text(at("kb.lua")); return {k: m[1] for k in ("layout", "variant", "options") if (m := re.search(rf'kb_{k} = "([^"]*)"', t))} if "kb_layout" in t else {}
def pointer():
    """(тема, розмір, через скільки секунд ховати, чи ховати під час друку)"""
    s = load("settings.json", {}); ask = lambda k: subprocess.run(["gsettings", "get", "org.gnome.desktop.interface", k], capture_output=True, text=True, timeout=4).stdout.strip().strip("'")
    look = size = ""
    if s.get("cursorLook", "system") != "system":
        try: look, size = ask("cursor-theme"), ask("cursor-size")
        except (OSError, subprocess.TimeoutExpired): pass
    return (look if re.fullmatch(r"[\w .+-]+", look) else ""), (size if size.isdigit() else "24"), int(s.get("cursorHide") or 0), bool(s.get("cursorTyping"))

NOTE = "пише Driftline, не редагуй: свої клавіші додавай у налаштуваннях"
q = lambda t: json.dumps(t, ensure_ascii=False)
RUNSH = f"{HOME}/scripts/run.sh"


# ── niri ──
def niri():
    act = {"close": "close-window", "float": "toggle-window-floating", "split": "consume-or-expel-window-left", "exit": "quit", "full": "fullscreen-window", "next": "focus-workspace-down", "prev": "focus-workspace-up", "none": 'spawn "true"'}
    move = {"focus": {"left": "focus-column-left", "right": "focus-column-right", "up": "focus-window-up", "down": "focus-window-down"}, "move": {"left": "move-column-left", "right": "move-column-right", "up": "move-window-up", "down": "move-window-down"},
            "resize": {"left": 'set-column-width "-50"', "right": 'set-column-width "+50"', "up": 'set-window-height "-50"', "down": 'set-window-height "+50"'}}
    l = []
    for mods, key, kind, what, flags in plan():
        a = move[kind][what] if kind in move else f"focus-workspace {what}" if kind == "space" else f"move-window-to-workspace {what}" if kind == "send" else "spawn-sh " + q(what) if kind in ("run", "app") else act.get(kind)
        if not a: continue
        wheel = {"mouse_down": "WheelScrollDown", "mouse_up": "WheelScrollUp"}.get(key); k = wheel or {"space": "Space"}.get(key.lower(), key)
        p = (" cooldown-ms=150" if wheel else "" if "repeat" in flags else " repeat=false") + (" allow-when-locked=true" if "locked" in flags and kind == "run" else "")
        l.append("    " + "+".join([m.capitalize() for m in ("super", "ctrl", "alt", "shift") if m in mods] + [k]) + p + " { " + a + "; }")
    a, b = colours(); kb = board(); look, size, idle, typing = pointer()
    t = f'// {NOTE}\nspawn-at-startup "bash" {q(RUNSH)}\nlayout {{\n    focus-ring {{\n        active-gradient from="#{a}" to="#{b}" angle=45\n    }}\n}}\n'
    if kb: t += "input {\n    keyboard {\n        xkb {\n" + "".join(f"            {k} {q(v)}\n" for k, v in kb.items() if v or k == "variant") + "        }\n    }\n}\n"
    cur = ([f"    xcursor-theme {q(look)}", f"    xcursor-size {size}"] if look else []) + (["    hide-when-typing"] if typing else []) + ([f"    hide-after-inactive-ms {idle * 1000}"] if idle else [])
    if cur: t += "cursor {\n" + "\n".join(cur) + "\n}\n"
    return t + "binds {\n" + "\n".join(l) + "\n}\n"


# ── Sway ──
def sway_look():
    a, b = colours(); look, size, idle, typing = pointer()
    return [f"client.focused #{a} #{a} #000000 #{b} #{a}", f"seat * hide_cursor {idle * 1000}", f"seat * hide_cursor when-typing {'enable' if typing else 'disable'}"] + ([f'seat * xcursor_theme "{look}" {size}'] if look else [])

def sway():
    act = {"close": "kill", "float": "floating toggle", "split": "layout toggle split", "exit": "exit", "full": "fullscreen toggle", "next": "workspace next_on_output", "prev": "workspace prev_on_output", "stash": "scratchpad show", "none": "nop"}
    size = {"left": "shrink width", "right": "grow width", "up": "shrink height", "down": "grow height"}; l = []
    for mods, key, kind, what, flags in plan():
        if kind in ("run", "app"):
            # кому й крапку з комою Sway вважає кінцем команди, тож складні команди йдуть закодованими
            a = "exec " + (what if re.fullmatch(r"[\w./@%+:= -]+", what) else f"echo {base64.b64encode(what.encode()).decode()} | base64 -d | sh")
        else: a = {"space": f"workspace number {what}", "send": f"move container to workspace number {what}", "focus": f"focus {what}", "move": f"move {what}", "resize": f"resize {size.get(what)} 50 px"}.get(kind) or act[kind]
        wheel = {"mouse_down": "button5", "mouse_up": "button4"}.get(key); k = wheel or {"space": "space", "return": "Return"}.get(key.lower(), key.lower() if len(key) == 1 else key)
        o = " --whole-window" if wheel else " --to-code" + ("" if "repeat" in flags else " --no-repeat") + (" --locked" if "locked" in flags and kind == "run" else "")
        l.append(f"bindsym{o} " + "+".join([{"super": "Mod4", "ctrl": "Ctrl", "alt": "Mod1", "shift": "Shift"}[m] for m in ("super", "ctrl", "alt", "shift") if m in mods] + [k]) + " " + a)
    kb = board(); t = f"# {NOTE}\nexec bash {RUNSH}\nfloating_modifier Mod4 normal\n" + "\n".join(sway_look()) + "\n"
    if kb: t += "input type:keyboard {\n" + "".join(f"    xkb_{k} {q(v)}\n" for k, v in kb.items() if v or k == "variant") + "}\n"
    return t + "\n".join(l) + "\n"


# ── driftwm: одного файла на все, тому свої рядки позначаємо, а перекриті чужі ховаємо за позначкою ──
MARK, HID = "  # driftline", "#~driftline~ "
def drift_clean(t): return "".join(l[len(HID):] if l.startswith(HID) else l for l in t.splitlines(True) if not l.rstrip().endswith(MARK.strip()))

def same(combo):
    p = combo.lower().split("+"); return frozenset("super" if m in ("mod", "super") else m for m in p[:-1]), p[-1]

def drift(t):
    t = drift_clean(t); lines = t.splitlines(); act = {"close": "close-window", "float": "toggle-pin-to-screen", "exit": "quit", "full": "toggle-fullscreen", "none": "none"}
    def put(section, rows, alike):
        """Дописує рядки в розділ; той самий ключ людини ховає."""
        i = next((n for n, l in enumerate(lines) if re.match(rf"\s*\[\s*{re.escape(section)}\s*\]", l)), None)
        if i is None: lines.extend(([""] if lines and lines[-1].strip() else []) + [f"[{section}]{MARK}"]); i = len(lines) - 1
        end = next((n for n in range(i + 1, len(lines)) if re.match(r"\s*\[", lines[n])), len(lines)); ours = {alike(k) for k, _ in rows}
        for n in range(i + 1, end):
            m = re.match(r"""\s*(?:"([^"]+)"|'([^']+)'|([\w-]+))\s*=""", lines[n])
            if m and alike(m[1] or m[2] or m[3]) in ours: lines[n] = HID + lines[n]
        lines[i + 1:i + 1] = [f"{k} = {v}{MARK}" for k, v in rows]
    rows = []
    for mods, key, kind, what, flags in plan():
        if key.startswith("mouse_") or kind in ("space", "send") and what > 4: continue
        a = {"run": ("spawn-locked " if "locked" in flags else "spawn ") + str(what), "app": "exec " + str(what), "space": f"go-to-bookmark {what}", "send": f"move-to-bookmark {what}", "focus": f"focus-nearest {what}", "move": f"move-to-snap {what}", "resize": f"resize-to-snap {what}"}.get(kind) or act.get(kind)
        if a: rows.append((q("+".join([m for m in ("super", "ctrl", "alt", "shift") if m in mods] + [key.lower() if not key.startswith("XF86") else key])), q(a)))
    put("keybindings", rows, lambda k: same(k.strip('"')))
    put("background", [("type", q("none"))], str.lower)      # інакше своє тло лягає поверх наших шпалер
    kb = board()
    if kb: put("input.keyboard", [(k, q(v)) for k, v in kb.items()], str.lower)
    start = q("bash " + RUNSH); first = next((n for n, l in enumerate(lines) if re.match(r"\s*\[", l)), len(lines))
    i = next((n for n in range(first) if re.match(r"\s*autostart\s*=\s*\[", lines[n])), None)
    if i is None: lines.insert(0, f"autostart = [{start}]{MARK}")
    else:
        head, rest = lines[i].split("[", 1); lines[i:i + 1] = [head + "[", f"    {start},{MARK}"] + ([rest] if rest.strip() else [])
    return "\n".join(lines) + "\n"


# ── labwc і Wayfire: лише те, що запускає саму оболонку; вікнами вони керують по-своєму ──
def labwc(t):
    t = re.sub(r"\s*<!-- driftline -->.*?<!-- /driftline -->", "", t, flags=re.S); esc = lambda s: s.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;").replace(">", "&gt;"); l = []
    for mods, key, kind, what, flags in plan():
        a = f'<action name="Execute" command="{esc("sh -c " + quote(what))}"/>' if kind in ("run", "app") else {"close": '<action name="Close"/>', "full": '<action name="ToggleFullscreen"/>', "exit": '<action name="Exit"/>'}.get(kind) or (f'<action name="GoToDesktop" to="{what}"/>' if kind == "space" else f'<action name="SendToDesktop" to="{what}"/>' if kind == "send" else None)
        if a and not key.startswith("mouse_"): l.append(f'    <keybind key="{"".join({"super": "W-", "ctrl": "C-", "alt": "A-", "shift": "S-"}[m] for m in ("super", "ctrl", "alt", "shift") if m in mods)}{key if len(key) > 1 and key != "SPACE" and key != "RETURN" else {"SPACE": "space", "RETURN": "Return"}.get(key, key.lower())}"{" allowWhenLocked=" + chr(34) + "yes" + chr(34) if "locked" in flags else ""}>{a}</keybind>')
    block = "\n    <!-- driftline -->\n" + "\n".join(l) + "\n    <!-- /driftline -->"
    if "</keyboard>" in t: return t.replace("</keyboard>", block + "\n  </keyboard>", 1)
    block = f"  <keyboard>\n    <default/>{block}\n  </keyboard>\n"
    for end in ("</labwc_config>", "</openbox_config>"):
        if end in t: return t.replace(end, block + end, 1)
    return f'<?xml version="1.0"?>\n<labwc_config>\n{block}</labwc_config>\n'

def quote(s): return "'" + s.replace("'", "'\\''") + "'"

def wayfire(t):
    t = re.sub(r"(?:(?<=\n)\n)?# driftline\n.*?# /driftline\n", "", t, flags=re.S); keys, auto = [], [f"driftline = bash {RUNSH}", "autostart_wf_shell = false"]
    names = {"comma": "COMMA", "period": "DOT", "escape": "ESC", "print": "SYSRQ", "return": "ENTER", "space": "SPACE", "minus": "MINUS", "equal": "EQUAL", "xf86audioraisevolume": "VOLUMEUP", "xf86audiolowervolume": "VOLUMEDOWN", "xf86audiomute": "MUTE", "xf86audiomicmute": "MICMUTE", "xf86audioplay": "PLAYPAUSE", "xf86audiopause": "PAUSECD",
             "xf86audionext": "NEXTSONG", "xf86audioprev": "PREVIOUSSONG", "xf86monbrightnessup": "BRIGHTNESSUP", "xf86monbrightnessdown": "BRIGHTNESSDOWN", "xf86poweroff": "POWER"}
    for n, (mods, key, kind, what, flags) in enumerate(p for p in plan() if p[2] in ("run", "app") and not p[1].startswith("mouse_")):
        k = names.get(key.lower(), key.upper())
        if re.fullmatch(r"[A-Z0-9]+", k): keys += [f"{'repeatable_' if 'repeat' in flags else ''}binding_dl{n} = {''.join(f'<{m}> ' for m in ('super', 'ctrl', 'alt', 'shift') if m in mods)}KEY_{k}", f"command_dl{n} = {what}"]
    for name, rows in (("command", keys), ("autostart", auto)):
        block = "# driftline\n" + "\n".join(rows) + "\n# /driftline\n"; head = re.search(rf"^\[{name}\][^\n]*\n", t, re.M)
        t = t[:head.end()] + block + t[head.end():] if head else t.rstrip("\n") + f"\n\n# driftline\n[{name}]\n" + "\n".join(rows) + "\n# /driftline\n"
    return t.lstrip("\n")


# ── файли ──
def config(kind):
    return {"niri": os.environ.get("NIRI_CONFIG") or f"{CONF}/niri/config.kdl", "sway": f"{CONF}/sway/config", "driftwm": os.environ.get("DRIFTWM_CONFIG") or f"{CONF}/driftwm/config.toml", "labwc": f"{CONF}/labwc/rc.xml", "wayfire": os.environ.get("WAYFIRE_CONFIG_FILE") or f"{CONF}/wayfire.ini"}[kind]
LINE = {"niri": f"include {q(at('niri.kdl'))}", "sway": f"include {at('sway.conf')}"}

def has(kind):
    t = text(config(kind))
    if kind == "niri": return bool(re.search(r'^\s*include\b.*/niri\.kdl"', t, re.M)) and "driftline" in t.lower()
    if kind == "sway": return bool(re.search(r"^\s*include\s+.*/sway\.conf", t, re.M)) and "driftline" in t.lower()
    return {"driftwm": MARK.strip(), "labwc": "<!-- driftline -->", "wayfire": "# /driftline"}[kind] in t

def valid(kind, t):
    if kind != "driftwm": return
    try: import tomllib
    except ImportError: return
    tomllib.loads(t)

def write(kind, first=False):
    """Оновлює згенероване. Чужий конфіг чіпає, лише якщо людина вже погодилась (setup)."""
    kind = kind.lower()
    if kind == "niri": return save(at("niri.kdl"), niri())
    if kind == "sway": return save(at("sway.conf"), sway())
    make = {"driftwm": drift, "labwc": labwc, "wayfire": wayfire}.get(kind)
    if not make or not (first or has(kind)): return False
    t = make(text(config(kind))); valid(kind, t); return save(config(kind), t)

SAMPLES = {"niri": ("/usr/share/doc/niri*/default-config.kdl", "/usr/share/doc/packages/niri/default-config.kdl", "/usr/share/niri/default-config.kdl", "/run/current-system/sw/share/doc/niri/default-config.kdl"), "sway": ("/etc/sway/config", "/usr/share/sway/config", "/usr/etc/sway/config", "/run/current-system/sw/etc/sway/config"),
           "labwc": ("/usr/share/doc/labwc/rc.xml", "/etc/xdg/labwc/rc.xml"), "wayfire": ("/usr/share/doc/wayfire*/examples/wayfire.ini", "/usr/share/wayfire/examples/wayfire.ini", "/usr/share/doc/wayfire*/wayfire.ini")}

def setup(kind):
    c = config(kind); t = text(c)
    if t and not os.access(c, os.W_OK):
        print(f"{c} is read-only, add this line to it: {LINE.get(kind, 'see README')}"); write(kind) if kind in LINE else None; return 0
    if not t.strip():
        t = next((text(f) for p in SAMPLES.get(kind, ()) for f in sorted(glob.glob(p))), "")
        # новий конфіг: чужої панелі в ньому бути не повинно, вона стала б поверх нашої
        if kind == "niri": t = re.sub(r'^(\s*spawn-at-startup "waybar".*)$', r"// \1", t, flags=re.M)
        if kind == "sway": t = re.sub(r"^bar \{.*?^\}\n", "", t, flags=re.S | re.M)
        if not os.path.exists(at("base.lua")): save(at("base.lua"), "return true\n")
    else:
        if not os.path.exists(at("base.lua")): save(at("base.lua"), "return false\n")      # свої клавіші вікон лишаються
        if not has(kind) and not os.path.exists(c + ".before-driftline"): shutil.copy2(c, c + ".before-driftline")
    if kind in LINE:
        write(kind)
        if not has(kind): save(c, t.rstrip("\n") + f"\n\n{'//' if kind == 'niri' else '#'} Driftline\n{LINE[kind]}\n")
    else:
        make = {"driftwm": drift, "labwc": labwc, "wayfire": wayfire}[kind]; t = make(t); valid(kind, t); save(c, t)
        if kind == "labwc":
            a = os.path.join(os.path.dirname(c), "autostart"); s = text(a)
            if "driftline" not in s: save(a, s + ("" if not s or s.endswith("\n") else "\n") + f"bash {RUNSH} & # driftline\n")
    return 0

def drop(kind):
    c = config(kind); t = text(c)
    if kind == "niri": t = re.sub(r'\n*(// Driftline\n)?[ \t]*include\b[^\n]*/niri\.kdl"[^\n]*\n?', "\n", t)
    elif kind == "sway": t = re.sub(r"\n*(# Driftline\n)?[ \t]*include\s+\S*/sway\.conf[^\n]*\n?", "\n", t)
    elif kind == "driftwm": t = drift_clean(t)
    elif kind == "labwc":
        t = re.sub(r"\s*<!-- driftline -->.*?<!-- /driftline -->", "", t, flags=re.S); a = os.path.join(os.path.dirname(c), "autostart")
        if "driftline" in text(a): save(a, "".join(l for l in text(a).splitlines(True) if "# driftline" not in l))
    elif kind == "wayfire": t = re.sub(r"(?:(?<=\n)\n)?# driftline\n.*?# /driftline\n", "", t, flags=re.S)
    if t != text(c): save(c, t)
    return 0


# ── що насправді стоїть на клавішах: для довідки й налаштувань ──
def seen(combo, action):
    p = re.split(r"\s*\+\s*", combo.strip()); a = action.strip(); first = a.split()[0] if a.split() else ""
    kind = "exec_cmd" if re.match(r"(spawn|exec)", a) else "close" if re.match(r"(close-window|kill)$", first) else "fullscreen" if "fullscreen" in a else "float" if re.search(r"floating|pin-to-screen", a) else \
        "send" if re.match(r"(move-(window|column)-to-workspace|move container to workspace|move-to-bookmark)", a) else "workspace" if re.match(r"(focus-workspace|workspace|go-to-bookmark)", a) else "resize" if re.match(r"(set-(column|window)|resize|switch-preset)", a) else \
        "focus" if re.match(r"(focus|center-nearest)", a) else "move" if re.match(r"move", a) else first
    return {"modmask": sum({MASK.get(m.lower(), 0) for m in p[:-1]}), "key": p[-1], "dispatcher": kind, "arg": a}

def niri_files(p, deep=0):
    t = text(p); yield t
    for i in re.findall(r'^\s*include\s+(?:optional=\S+\s+)?"([^"]+)"', t, re.M) if deep < 5 else []: yield from niri_files(os.path.join(os.path.dirname(os.path.realpath(p)), os.path.expanduser(i)), deep + 1)

def niri_binds():
    out = {}
    for t in niri_files(config("niri")):
        for c, a in re.findall(r'^\s*((?:\w+\+)*\w+)(?:[ \t]+[\w-]+=(?:"[^"]*"|\S+))*[ \t]*\{[ \t]*((?:"(?:\\.|[^"\\])*"|[^;}"\n])+);?[ \t]*\}', re.sub(r"^\s*(//|/-).*$", "", t, flags=re.M), re.M):
            b = seen(c, a); out[(b["modmask"], b["key"].lower())] = b
    return list(out.values())

def niri_keyboard():
    got = {}
    for t in niri_files(config("niri")):
        m = re.search(r"xkb\s*\{(.*?)\}", re.sub(r"^\s*(//|/-).*$", "", t, flags=re.M), re.S)
        if m: got.update({k: v for k, v in re.findall(r'^\s*(layout|variant|options)\s+"([^"]*)"', m[1], re.M)})
    return got

def sway_text(main):
    """Конфіг Sway зі своїми include і підставленими змінними."""
    def more(t, base, deep=0):
        out = []
        for l in re.sub(r"\\\n\s*", "", t).splitlines():
            m = re.match(r"\s*include\s+(.+)", l)
            if not m or deep > 4: out.append(l); continue
            for f in sorted(glob.glob(os.path.join(base, os.path.expanduser(m[1].strip().strip('"'))))): out += more(text(f), os.path.dirname(f), deep + 1)
        return out
    names, out = {}, []
    for l in more(main, f"{CONF}/sway"):
        if l.lstrip().startswith("#"): continue
        for k in sorted(names, key=len, reverse=True): l = l.replace(k, names[k])
        m = re.match(r"\s*set\s+(\$\S+)\s+(.+)", l)
        if m: names[m[1]] = m[2]
        out.append(l)
    return out

def sway_binds(main):
    out = {}
    for l in sway_text(main):
        m = re.match(r"\s*bindsym\s+((?:--\S+\s+)*)(\S+)\s+(.+)", l)
        if m: b = seen(m[2], m[3]); out[(b["modmask"], b["key"].lower())] = b
    return list(out.values())

def sway_keyboard(main): return {k: v.strip().strip('"') for l in sway_text(main) for k, v in re.findall(r"\bxkb_(layout|variant|options)\s+(.+)", l)}

def drift_keyboard():
    try:
        import tomllib
        k = tomllib.loads(text(config("driftwm"))).get("input", {}).get("keyboard", {}); return {x: str(k[x]) for x in ("layout", "variant", "options") if x in k}
    except (ImportError, ValueError): return {}


if __name__ == "__main__":
    what, kind = (sys.argv[1:] + ["", ""])[:2]; kind = kind.lower()
    if kind not in ("niri", "sway", "driftwm", "labwc", "wayfire"): sys.exit(__doc__)
    try: sys.exit({"setup": setup, "drop": drop, "has": lambda k: 0 if has(k) else 1, "write": lambda k: write(k) and 0}[what](kind))
    except ValueError as e: print(f"The config was left as it is: {e}"); sys.exit(1)
