#!/usr/bin/env python3
"""Кольори зі шпалери.
palette.py show   надрукувати JSON: кольори, які є на шпалері, і який акцент вийде з кожного
palette.py set    взяти вибраний (або найпомітніший) і записати тему; друкує «акцент другий тло текст» для apply.sh
Налаштування: matugenStyle (vivid, soft, photo, mono), matugenPick (колір) і matugenFor (для якої шпалери його вибрали)."""
import fcntl, json, math, os, shutil, subprocess, sys, tempfile

FILE = os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "settings.json")
COUNT = 8
# стиль: схема matugen для тла й тексту
STYLES = {"vivid": "scheme-vibrant", "soft": "scheme-tonal-spot", "photo": "scheme-fidelity", "mono": "scheme-monochrome"}


def lab(r, g, b):
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = f(r / 255), f(g / 255), f(b / 255)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459085 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s


def rgb(l, c, h):
    while True:   # колір, якого екран не покаже, робимо блідішим, а не іншим
        a, b = c * math.cos(h), c * math.sin(h)
        x, y, z = (l + 0.3963377774 * a + 0.2158037573 * b) ** 3, (l - 0.1055613458 * a - 0.0638541728 * b) ** 3, (l - 0.0894841775 * a - 1.291485548 * b) ** 3
        v = 4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z, -1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z, -0.0041960863 * x - 0.7034186147 * y + 1.707614701 * z
        if c < 0.004 or all(-0.002 <= i <= 1.002 for i in v): break
        c *= 0.96
    f = lambda c: 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
    return "%02x%02x%02x" % tuple(max(0, min(255, round(255 * f(max(0, c))))) for c in v)


def accent(color, style, light):
    """З кольору шпалери робимо такий, що видно на тлі теми."""
    l, a, b = lab(*bytes.fromhex(color)); c, h = math.hypot(a, b), math.atan2(b, a)
    if style == "mono": return rgb(0.4 if light else 0.87, 0, 0)
    if style == "soft": return rgb(0.5 if light else 0.82, 0.085, h)
    if style == "photo": return rgb(min(0.56, max(0.42, l)) if light else min(0.82, max(0.66, l)), max(c, 0.05), h)
    return rgb(0.52 if light else 0.75, min(0.2, max(0.14, c * 1.5)), h)


def partner(color, found):
    """Другий колір для переходів: з тієї ж шпалери, але не протилежний, бо посередині вийшов би бруд."""
    hue = lambda x: math.atan2(*lab(*bytes.fromhex(x))[:0:-1])
    for x in found:
        if 0.35 < abs(math.remainder(hue(x) - hue(color), math.tau)) < 1.6: return x
    return color

def colors(path):
    """Різні відтінки з картинки, спершу найпомітніші. Друге значення: чи картинка взагалі кольорова."""
    # через файл, а не вивід: політика ImageMagick в openSUSE не дає писати в «-»
    with tempfile.NamedTemporaryFile(suffix=".rgb") as t:
        subprocess.run(["magick", "-define", "jpeg:size=400x400", path + "[0]", "-resize", "120x120>", "-background", "black", "-alpha", "remove", "-colorspace", "sRGB", "-depth", "8", "rgb:" + t.name],
                       capture_output=True, timeout=30, check=True)
        raw = open(t.name, "rb").read()
    bins = [[0.0, 0.0, 0.0, 0.0] for _ in range(36)]   # вага, світлота, a, b
    n = len(raw) // 3; lively = 0; tint = [0.0, 0.0]
    for i in range(0, n * 3, 3):
        l, a, b = lab(raw[i], raw[i + 1], raw[i + 2]); c = math.hypot(a, b)
        tint[0] += a; tint[1] += b
        if c < 0.035 or l < 0.15 or l > 0.97: continue
        lively += 1
        t = bins[int(math.degrees(math.atan2(b, a)) % 360 // 10)]; w = c * c * min(1, l / 0.55)   # темне менш помітне
        t[0] += w; t[1] += l * w; t[2] += a * w; t[3] += b * w
    n = max(1, n); found = []
    total = sum(t[0] for t in bins) or 1
    for i in sorted(range(36), key=lambda i: -(bins[i][0] + 0.5 * (bins[i - 1][0] + bins[(i + 1) % 36][0]))):
        near = [bins[i - 1], bins[i], bins[(i + 1) % 36]]; w = sum(t[0] for t in near)
        if not bins[i][0] or w / total < 0.004: continue
        l, a, b = (sum(t[k] for t in near) / w for k in (1, 2, 3)); h = math.atan2(b, a)
        if any(abs(math.remainder(h - x[2], math.tau)) < math.radians(24) for x in found): continue
        found.append((l, math.hypot(a, b), h))
        if len(found) == COUNT: break
    colored = lively / n > 0.02 and bool(found)
    if not found: found = [(0.6, 0.08, math.atan2(tint[1], tint[0]) if math.hypot(*tint) / n > 0.002 else math.radians(265))]
    # на одноколірній шпалері доповнюємо відтінками, які пасують до головного
    l, c, h = found[0]
    for turn in (30, -30, 180, 120, -120, 60, -60, 90):
        x = h + math.radians(turn)
        if len(found) < COUNT and all(abs(math.remainder(x - y[2], math.tau)) >= math.radians(24) for y in found): found.append((max(0.5, min(0.75, l)), max(c, 0.09), x))
    return [rgb(*x) for x in found], colored


def scheme(color, style, light, found):
    mode = "light" if light else "dark"
    if not shutil.which("matugen"):   # є не в кожній системі: тло й текст рахуємо самі, того ж відтінку
        _, a, b = lab(*bytes.fromhex(color)); x = math.atan2(b, a); c = 0 if style == "mono" else 0.012
        return accent(color, style, light), accent(partner(color, found), style, light), rgb(0.975 if light else 0.185, c * (0.6 if light else 1), x), rgb(0.23 if light else 0.92, c, x)
    d = json.loads(subprocess.run(["matugen", "color", "hex", "#" + color, "-t", STYLES[style], "-m", mode, "--dry-run", "--json", "strip"], capture_output=True, text=True, timeout=20, check=True).stdout)["colors"]
    base = lambda name: d[name][mode]["color"].lstrip("#")
    return accent(color, style, light), accent(partner(color, found), style, light), base("surface"), base("on_surface")


def main():
    # швидко гортають шпалери: чекаємо попередній запуск і читаємо налаштування вже після нього, тоді лишається остання
    if sys.argv[1] == "set":
        cache = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "driftline"); os.makedirs(cache, exist_ok=True)
        lock = open(os.path.join(cache, "palette.lock"), "w"); fcntl.flock(lock, fcntl.LOCK_EX)
    with open(FILE) as f: s = json.load(f)
    wall = s.get("wallpaper", ""); light = s.get("matugenMode") == "light"
    found, colored = colors(wall)
    style = s.get("matugenStyle"); style = style if style in STYLES else "vivid"
    pick = s.get("matugenPick", "").lstrip("#") if s.get("matugenFor") == wall else ""
    if pick not in found: pick = ""
    if sys.argv[1] == "show":
        # у сірому стилі показуємо самі кольори: інакше всі кружечки однакові
        return print(json.dumps({"wall": wall, "colors": [{"from": c, "accent": accent(c, "photo" if style == "mono" else style, light)} for c in found], "pick": pick or found[0]}))
    # чорно-біла шпалера: сама собою не стає кольоровою, доки людина не вибере колір
    a, b, bg, fg = scheme(pick or found[0], style if colored or pick else "mono", light, found)
    with open(FILE) as f: s = json.load(f)
    s.update(matugen=True, color1="#" + a, color2="#" + b, background="#f2" + bg, textColor="#" + fg, cardColor="#14000000" if light else "#14ffffff")
    with open(FILE + ".new", "w") as f: json.dump(s, f, ensure_ascii=False, indent=2)
    shutil.copymode(FILE, FILE + ".new"); os.replace(FILE + ".new", FILE)
    print(a, b, bg, fg)


if __name__ == "__main__":
    main()
