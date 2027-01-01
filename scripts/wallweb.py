#!/usr/bin/env python3
"""Шпалери з інтернету без жодних ключів: Wallhaven (лише пристойне) і Wikimedia Commons (вільні фото).
wallweb.py find МОВА СТОРІНКА ЗАПИТ: рядки JSON {"id", "pic" (готова мініатюра), "w", "h", "url", "by"}, наприкінці {"end": чи є ще} або {"bad": "net"}.
wallweb.py get ТЕКА НАЗВА АДРЕСА: «p 0.42» дорогою, потім «ok шлях» або «bad».
Назовні йде тільки сам запит. Обидва сайти розуміють переважно англійську, тож слово перекладає Wikidata."""
import concurrent.futures as cf, hashlib, json, os, re, sys, tempfile, threading, urllib.error, urllib.parse, urllib.request
sys.dont_write_bytecode = True
import swift

UA = {"User-Agent": "driftline-shell (https://github.com/z0350147-del/driftline)"}
MOST = 80 << 20
KINDS = ((b"\xff\xd8\xff", "jpg"), (b"\x89PNG", "png"), (b"RIFF", "webp"))
OK_HOST = re.compile(r"^https://(w\.wallhaven\.cc|upload\.wikimedia\.org)/")


def read(url, wait=9, **q):
    if q: url += "?" + urllib.parse.urlencode(q)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=wait) as r: return r.read(8 << 20)


def api(url, **q): return json.loads(read(url, **q))


# ── переклад ──
# прикметники й часті слова: Wikidata знає лише назви речей. Закінчення відрізаємо, тому тут самі початки слів
STEMS = {k: v for v, ks in {"winter": "зим", "summer": "літн літо лет", "autumn": "осін осен", "spring": "весн", "night": "ніч ноч", "dark": "темн", "black": "чорн черн", "white": "біл бел", "red": "червон красн",
    "blue": "син блакит голуб", "green": "зелен", "pink": "рожев розов", "purple": "фіолет фиолет", "snow": "сніг сніж снег снеж", "mountain": "гор", "forest": "ліс лес", "sea": "мор", "ocean": "океан", "city": "міст город", "car": "машин авто тачк",
    "sky": "неб", "space": "космос космі", "stars": "зір зор звезд", "sunset": "захід закат", "sunrise": "світан рассвет", "nature": "природ", "cat": "кіт кот кішк кошк", "dog": "соба песик", "wolf": "вовк волк", "flowers": "квіт цвет", "rain": "дощ дожд",
    "fog": "туман", "lake": "озер", "river": "річк рек", "house": "буд дом хат", "girl": "дівч девуш", "anime": "аніме аниме", "minimalism": "мініма минима", "abstract": "абстрак", "neon": "неон", "game": "ігр игр гр", "beach": "пляж", "fire": "вог огон огн",
    "water": "вод", "moon": "місяц місяч лун", "beautiful": "гарн красив", "old": "стар", "sport": "спорт"}.items() for k in ks.split()}


def stem(w):
    w = w.lower()
    if re.search(r"\d", w): return w.translate(str.maketrans("абвгдеєжзіийклмнопрстуфхц", "abvgdeejziijklmnoprstufhc"))      # «м5», «911»
    return next((STEMS[w[:n]] for n in range(len(w), 1, -1) if w[:n] in STEMS and (n > 3 or len(w) - n < 5)), "")


def word(t, langs):
    for l in langs:
        try: hits = api("https://www.wikidata.org/w/api.php", action="wbsearchentities", search=t, language=l, uselang="en", format="json", limit=3, wait=5)["search"]
        except (OSError, ValueError, KeyError): continue
        for h in hits:
            n = h.get("label", "")
            # лише точний збіг: «ліс» не має стати чиїмось прізвищем
            if n.isascii() and h.get("match", {}).get("text", "").lower() == t.lower() and not re.search(r"family name|given name|disambiguation|surname", h.get("description", "")): return n
    return ""


def english(t, lang):
    native = not t.isascii()
    if not native and lang not in ("pl", "de", "es"): return t
    langs = ["uk", "ru"] if re.search("[а-яіїєґ]", t, re.I) else [lang if lang != "en" else "de"]
    if re.search("[ыэъё]", t, re.I): langs = ["ru", "uk"]
    parts = t.split()
    if not t.isascii():
        known = [stem(p) or (p if p.isascii() else "") for p in parts]
        if all(known): return " ".join(known)
    got = word(t, langs)
    if got: return got
    if len(parts) > 1:
        with cf.ThreadPoolExecutor(4) as x: parts = [n or p for n, p in zip(x.map(lambda p: stem(p) or word(p, langs), parts), parts)]
    return " ".join(p for p in parts if p.isascii()) or t


# ── джерела ──
def haven(q, page, least):
    ask = dict(q=q, categories="110", purity="100", sorting="relevance", order="desc", atleast=least, ratios="landscape", page=page)
    try:
        d = api("https://wallhaven.cc/api/v1/search", wait=6, **ask)
        return [dict(id=x["id"], thumb=x["thumbs"]["large"], w=x["dimension_x"], h=x["dimension_y"], url=x["path"], by="Wallhaven") for x in d["data"]], d["meta"]["last_page"] > page
    except (OSError, ValueError, KeyError): pass
    # їхній API часом лежить, а сам сайт працює
    t = read("https://wallhaven.cc/search", wait=14, **ask).decode("utf-8", "replace"); out = []
    for m in re.finditer(r'<figure[^>]*data-wallpaper-id="(\w+)".*?</figure>', t, re.S):
        i, res = m[1], re.search(r'wall-res">(\d+) x (\d+)', m[0])
        if res and "thumb-sfw" in m[0]: out.append(dict(id=i, thumb=f"https://th.wallhaven.cc/lg/{i[:2]}/{i}.jpg", w=int(res[1]), h=int(res[2]),
                        url=f"https://w.wallhaven.cc/full/{i[:2]}/wallhaven-{i}.{'png' if 'class=\"png\"' in m[0] else 'jpg'}", by="Wallhaven"))
    return out, len(out) >= 24


def commons(q, page):
    """Спершу знімки, які самі вікіпедисти визнали якісними, далі решта."""
    out, more, seen = [], False, set()
    for extra in ("haswbstatement:P6731=Q63348049|P6731=Q63348069", ""):
        try: d = api("https://commons.wikimedia.org/w/api.php", wait=12, action="query", generator="search", gsrnamespace=6, gsrlimit=18, gsroffset=(page - 1) * 18, format="json",
                     gsrsearch=f"{q} filetype:bitmap filewidth:>2500 {extra}".strip(), prop="imageinfo", iiprop="url|size|mime", iiurlwidth=640)
        except (OSError, ValueError): continue
        if "error" in d: break      # їхній пошук перевантажений, таке минає
        more = more or "continue" in d
        for p in sorted(d.get("query", {}).get("pages", {}).values(), key=lambda p: p.get("index", 0)):
            i = (p.get("imageinfo") or [{}])[0]; w, h = i.get("width", 0), i.get("height", 1)
            if i.get("mime") not in ("image/jpeg", "image/png", "image/webp") or not 1.3 < w / h < 2.6 or p["pageid"] in seen: continue
            seen.add(p["pageid"])
            # велетнів беремо зменшеними до 4K: оригінал може важити сотню мегабайтів
            url = i["url"] if w <= 3840 else re.sub(r"/\d+px-", "/3840px-", i["thumburl"])
            out.append(dict(id="c%d" % p["pageid"], thumb=i["thumburl"], w=min(w, 3840), h=h if w <= 3840 else round(h * 3840 / w), url=url, by="Wikimedia"))
    return out, more


CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "driftline/web")


def tidy():
    """Мініатюри пошуку живуть добу."""
    import time
    try:
        for e in os.scandir(CACHE):
            if time.time() - e.stat().st_mtime > 86400: os.remove(e.path)
    except OSError: pass


def show(o):
    """Картку показуємо, коли її мініатюра вже на диску."""
    to = os.path.join(CACHE, hashlib.md5(o["thumb"].encode()).hexdigest() + ".jpg")
    try:
        if not os.path.exists(to):
            b = read(o["thumb"], 8)
            if not any(b.startswith(m) for m, _ in KINDS): return
            tmp = to + ".%d" % threading.get_ident()
            with open(tmp, "wb") as f: f.write(b)
            os.replace(tmp, to)
    except OSError: return
    print(json.dumps({**{k: o[k] for k in ("id", "w", "h", "url", "by")}, "pic": to}), flush=True)


def find(lang, page, q):
    os.makedirs(CACHE, exist_ok=True); tidy(); pool = cf.ThreadPoolExecutor(12); seen = set()
    def put(l):
        for o in l:
            if o["id"] not in seen: seen.add(o["id"]); pool.submit(show, o)
    page = max(1, int(page)); q = english(re.sub(r"\s+", " ", q).strip()[:80], lang); got, more, bad = {}, False, 0
    with cf.ThreadPoolExecutor(3) as x:
        jobs = {x.submit(haven, q, page, "2560x1440"): "a", x.submit(commons, q, page): "b"}
        for j in cf.as_completed(jobs):
            try: l, m = j.result()
            except Exception: bad += 1; continue
            more = more or m
            put(l)
            if jobs[j] == "a" and len(l) < 10 and page == 1:       # дуже чітких мало: беремо й Full HD
                try:
                    put(haven(q, 1, "1920x1080")[0])
                except Exception: pass
    pool.shutdown()
    print(json.dumps({"bad": "net"} if bad and not seen else {"end": not more, "q": q}), flush=True)


def get(folder, name, url):
    if not OK_HOST.match(url): raise ValueError(url)
    tries = [url] + ([url[:-3] + ("png" if url.endswith("jpg") else "jpg")] if "wallhaven" in url else [])
    for u in tries:
        try: r = urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=15); break
        except urllib.error.HTTPError as e:
            if e.code != 404 or u == tries[-1]: raise
    size, n, head = int(r.headers.get("Content-Length") or 0), 0, b""
    if size > MOST: raise ValueError("big")
    os.makedirs(folder, exist_ok=True); fd, tmp = tempfile.mkstemp(dir=folder, prefix=".web-"); last = 0
    try:
        with r, os.fdopen(fd, "wb") as f:
            while b := r.read(1 << 16):
                head = head or b[:12]; n += len(b); f.write(b)
                if n > MOST: raise ValueError("big")
                if size and n / size - last > 0.02: last = n / size; print("p %.2f" % last, flush=True)
        kind = next((k for m, k in KINDS if head.startswith(m)), None)
        if not kind or size and n != size: raise ValueError("not a picture")
        slug = re.sub(r"[^\w-]+", "-", name.lower()).strip("-")[:48] or "wallpaper"
        to = os.path.join(folder, f"web_{slug}.{kind}"); os.chmod(tmp, 0o644); os.replace(tmp, to); print("ok " + to, flush=True)
    finally:
        if os.path.exists(tmp): os.remove(tmp)


if __name__ == "__main__":
    try: find(*sys.argv[2:5]) if sys.argv[1] == "find" else get(*sys.argv[2:5])
    except Exception as e:
        print("bad" if sys.argv[1] == "get" else json.dumps({"bad": type(e).__name__}), flush=True); sys.exit(1)
