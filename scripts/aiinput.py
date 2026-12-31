# курсор і клавіатура для ШІ. Hyprland має один системний вказівник, тож ШІ показує власний (qml/ai/AiCursor.qml),
# а справжній на мить переноситься в точку, клацає й повертається на місце
import json, re, subprocess, time

BUTTONS = {"left": "0xC0", "right": "0xC1", "middle": "0xC2"}
MODS = {"ctrl": "ctrl", "control": "ctrl", "shift": "shift", "alt": "alt", "super": "logo", "win": "logo", "meta": "logo"}
# у терміналі набраний текст є командою; менеджери паролів і запити прав небезпечні навіть від кліку
TERMINALS = r"kitty|\bfoot|alacritty|wezterm|ghostty|konsole|ptyxis|terminal|xterm|tmux"
GUARDED = r"keepass|bitwarden|1password|polkit|pinentry|seahorse|kwallet|gcr-prompter"
PROMPTS = r"polkit|pinentry|gcr-prompter|rofi|wofi|fuzzel"


class Broken(Exception):
    """Ввести не вдалося; текст піде моделі."""


def out(*c, timeout=10):
    try: r = subprocess.run(c, capture_output=True, timeout=timeout)
    except FileNotFoundError: raise Broken(f"{c[0]} is not installed. Ask the user to install ydotool and wtype.")
    if r.returncode: raise Broken(f"{c[0]} failed. ydotool needs its daemon: systemctl --user enable --now ydotool" if c[0] == "ydotool" else f"{c[0]} failed.")
    return r.stdout.decode("utf-8", "replace").strip()


def query(what):
    try: return json.loads(out("hyprctl", "-j", what))
    except ValueError: raise Broken("Hyprland did not answer.")


def locked(): return out("hyprctl", "locked") == "true"


def dispatch(lua):
    if out("hyprctl", "dispatch", lua) != "ok": raise Broken("Hyprland refused the action.")


def cursor():
    x, y = out("hyprctl", "cursorpos").split(",")
    return int(float(x)), int(float(y))


def move(x, y): dispatch("hl.dsp.cursor.move({ x = %d, y = %d })" % (x, y))


def window_at(x, y):
    """Верхнє видиме вікно під точкою або None."""
    shown = set()
    for m in query("monitors"):
        shown.add(m["activeWorkspace"]["id"])
        if m.get("specialWorkspace", {}).get("id"): shown.add(m["specialWorkspace"]["id"])
    hit = [w for w in query("clients") if w.get("mapped") and not w.get("hidden") and (w.get("pinned") or w["workspace"]["id"] in shown)
           and w["at"][0] <= x < w["at"][0] + w["size"][0] and w["at"][1] <= y < w["at"][1] + w["size"][1]]
    return min(hit, key=lambda w: (not w.get("fullscreen"), w["workspace"]["id"] >= 0, not w.get("floating"), w.get("focusHistoryID", 999)), default=None)


def active():
    w = query("activewindow")
    return w if w.get("address") else None


def find(address): return next((w for w in query("clients") if w["address"] == address), None)


def guarded(window, keys=False):
    name = ((window or {}).get("class", "") + " " + (window or {}).get("initialClass", "")).lower()
    return bool(re.search(GUARDED + ("|" + TERMINALS if keys else ""), name))


def prompting():
    """Чи відкрито шар із запитом пароля або запуском команд: серед вікон його нема."""
    return any(re.search(PROMPTS, layer.get("namespace", ""), re.I) for m in query("layers").values() for level in m["levels"].values() for layer in level)


def chord(keys):
    """'ctrl+shift+t' -> (модифікатори, клавіша)"""
    parts = [p.strip() for p in keys.split("+")]
    mods, key = [], parts[-1]
    for p in parts[:-1]:
        if p.lower() not in MODS: raise Broken("Unknown modifier: " + p)
        mods.append(MODS[p.lower()])
    if not re.fullmatch(r"[A-Za-z0-9_]+", key): raise Broken("Write keys as XKB names, for example Return, Tab, Escape, ctrl+l, ctrl+plus.")
    return mods, {"enter": "Return", "esc": "Escape", "backspace": "BackSpace", "del": "Delete"}.get(key.lower(), key)


def loud(mods, key):
    """Сполучення, якими командують самою системою або щось стирають."""
    return "logo" in mods or {"ctrl", "alt"} <= set(mods) or key == "Delete" or ("alt" in mods and key == "F4")


def click(x, y, button, count):
    """Клацає й повертає курсор людині. Віддає вікно, яке після цього має фокус."""
    back = cursor()
    try:
        move(x, y); time.sleep(0.04)
        for _ in range(count):
            out("ydotool", "click", BUTTONS[button]); time.sleep(0.08)
        return active()
    finally: move(*back)


def scroll(x, y, steps):
    back = cursor()
    try:
        move(x, y); time.sleep(0.04)
        out("ydotool", "mousemove", "--wheel", "--", "0", str(-steps)); time.sleep(0.08)
    finally: move(*back)


def keyboard(address, send):
    """Дає фокус потрібному вікну, шле клавіші й повертає все, як було."""
    was, back = active(), cursor()
    move_focus = address and (not was or was["address"] != address)
    try:
        if move_focus:
            dispatch('hl.dsp.focus({ window = "address:%s" })' % address); time.sleep(0.08)
            now = active()
            if not now or now["address"] != address: raise Broken("Could not focus the window to type into.")
        send()
    finally:
        if move_focus:
            if was: dispatch('hl.dsp.focus({ window = "address:%s" })' % was["address"])
            move(*back)


def write(text): out("wtype", "--", text, timeout=60)


def press(mods, key):
    out("wtype", *[x for m in mods for x in ("-M", m)], "-k", key, *[x for m in reversed(mods) for x in ("-m", m)])
