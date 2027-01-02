#!/usr/bin/env python3
# вигляди, якими діляться люди: кольори, віджети й назва шпалери з набору. Чужому не віримо: лишаємо тільки знайомі поля, числа й короткі назви
# looks.py pack < json          код, яким можна поділитись
# looks.py read < текст         вигляд із коду (код може стояти посеред повідомлення)
# looks.py get <номер> <кеш>     вигляд зі спільноти (номер заявки на GitHub або назва з набору сайту). Рядками: сам вигляд, далі «pic шлях», «p відсоток», «done»
# looks.py wall <номер> <тека> <кеш> <назва файлу> [де вже лежить]   його шпалера; якщо її вже взяли наперед або вона вже на місці, інтернет не потрібен
import base64, glob, json, math, os, re, socket, sys, threading, unicodedata, urllib.error, urllib.request, zlib
# деякі роутери гублять одну з двох одночасних відповідей, і кожна адреса шукалась би 5 секунд. Питаємо по черзі
os.environ.setdefault("RES_OPTIONS", "single-request")
ask, known, gate = socket.getaddrinfo, {}, threading.Lock()
def once(*a, **k):      # і кожну лише раз: знімок і шпалера лежать на тому самому сервері
    with gate:
        key = (a, tuple(sorted(k.items())))
        if key not in known: known[key] = ask(*a, **k)
        return known[key]
socket.getaddrinfo = once
SITE = os.environ.get("DRIFTLINE_LOOKS", "https://z0350147-del.github.io/driftline/looks/")
API = os.environ.get("DRIFTLINE_ISSUES", "https://api.github.com/repos/z0350147-del/driftline/issues/")
MARK = "driftline1:"
PARTS = ("pill", "clock", "date", "music", "thread", "hint")

def word(v, pat=r"[A-Za-z0-9]{1,20}"): return v if isinstance(v, str) and re.fullmatch(pat, v) else None
def num(v, a, b):
    if isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v): return None
    return round(min(b, max(a, v)), 4)
def say(v, n): return re.sub(r"\s+", " ", re.sub(r"[<>&\x00-\x1f\x7f-\x9f\u200b-\u200f\u2028-\u202e\u2066-\u2069]", " ", v if isinstance(v, str) else "")).strip()[:n]
def widgets(l):
    out = []
    for o in l[:40] if isinstance(l, list) else []:
        if not isinstance(o, list) or len(o) < 5: continue
        w = [word(o[0]), word(o[1]), num(o[2], -400, 1920), num(o[3], -400, 1080), num(o[4], 0.5, 2.5)]
        if None in w: continue
        p = o[6] if len(o) > 6 else 0
        p = num(p, 0, 20) if isinstance(p, (int, float)) else word(p)
        out.append(w + [bool(o[5]) if len(o) > 5 else False] + ([p] if p else []))
    return out
def face(d):
    out = {}
    for k in PARTS:
        v = d.get(k) if isinstance(d, dict) else None
        if not isinstance(v, dict): continue
        o = {"hide": v["hide"]} if isinstance(v.get("hide"), bool) else {}
        for n, a, b in (("x", 0, 1), ("y", 0, 1), ("k", 0.3, 3), ("paint", 0, 20)):
            if num(v.get(n), a, b) is not None: o[n] = num(v[n], a, b)
        if word(v.get("look")): o["look"] = v["look"]
        out[k] = o
    return out
def clean(d):
    if not isinstance(d, dict): return None
    c = d.get("c")
    if not isinstance(c, list) or len(c) != 3 or not all(word(x, r"[0-9a-fA-F]{6}") for x in c): return None
    o = {"name": say(d.get("name"), 32) or "Driftline", "by": say(d.get("by"), 24), "c": [x.lower() for x in c], "desk": widgets(d.get("desk"))}
    for k, a, b in (("radius", 0, 60), ("card", 0, 40)):
        if num(d.get(k), a, b) is not None: o[k] = int(num(d[k], a, b))
    if word(d.get("skin")): o["skin"] = d["skin"]
    if isinstance(d.get("lock"), list): o["lock"] = widgets(d["lock"]); o["look"] = face(d.get("look"))
    if word(d.get("wall"), r"driftline-[a-z0-9-]{1,40}\.jpg"): o["wall"] = d["wall"]
    return o if o["desk"] or o.get("lock") else None
def unpack(text):
    m = re.search(MARK + r"([A-Za-z0-9_-]{20,20000})", text)
    if not m: return None
    try:
        raw = base64.urlsafe_b64decode(m[1] + "=" * (-len(m[1]) % 4)); z = zlib.decompressobj(); b = z.decompress(raw, 200000)
        return clean(json.loads(b)) if z.eof else None
    except (ValueError, zlib.error, RecursionError): return None
# ── спільнота живе на GitHub: кожен вигляд це відкрита заявка з міткою look ──
def get(url, most, tell=None):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Driftline"}), timeout=40) as r:
        size = int(r.headers.get("Content-Length") or 0) if tell else 0; b = b""; was = 0
        while len(b) <= most and (x := r.read(65536)):
            b += x
            if size and (p := min(99, len(b) * 100 // size)) >= was + 4: was = p; tell(p)
    if len(b) > most: raise ValueError(url)
    return b
FILE = r"https://(?:github\.com/user-attachments/assets/[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}|raw\.githubusercontent\.com/z0350147-del/driftline/[0-9a-f]{40}/(?:shot|wall)\.jpg|driftline-login\.driftline-shell\.workers\.dev/f/[0-9a-f]{32}\.jpg)"
KINDS = ((b"\xff\xd8\xff", ".jpg"), (b"\x89PNG", ".png"), (b"RIFF", ".webp"))
def photo(url, most, tell=None):
    b = get(url, most, tell); k = next((e for m, e in KINDS if b.startswith(m)), None)
    if not k or k == ".webp" and b[8:12] != b"WEBP": raise ValueError("picture")
    return b, k
def parts(body):
    """Поля форми: заголовок «### Назва», під ним відповідь. Перший такий заголовок і є справжній."""
    out = {}; l = re.split(r"^### (.+?)[ \t]*$", body.replace("\r", ""), flags=re.M)
    for k, v in zip(l[1::2], l[2::2]): out.setdefault(k.strip(), "" if v.strip() == "_No response_" else v.strip())
    return out
def row(i):
    if word(i, r"[a-z][a-z0-9-]{2,40}"):         # з набору самого сайту
        x = next((x for x in json.loads(get(SITE + "starter/list.json", 200000)) if x["wall"] == i + "-wall.jpg"), None)
        return x and dict(title=x["title"], code=x["code"], by="Driftline", likes=0, shot=SITE + "starter/" + i + ".jpg", wall=SITE + "starter/" + i + "-wall.jpg", wall_name=x["wall_name"])
    if not word(i, r"[1-9][0-9]{0,8}"): raise ValueError("id")
    try: d = json.loads(get(API + i, 300000))
    except urllib.error.HTTPError as e:
        if e.code in (404, 410): return None
        raise
    if d["state"] != "open" or "pull_request" in d or not any(l["name"] == "look" for l in d["labels"]): return None
    p = parts(d["body"] or ""); pic = lambda k: (re.findall(FILE, p.get(k, "")) or [""])[0]
    return dict(title=d["title"], code=p.get("Look code", ""), by=d["user"]["login"], likes=d["reactions"]["+1"], shot=pic("Screenshot of the desktop"), wall=pic("Wallpaper"), wall_name=p.get("Wallpaper name") or d["title"])
def keep(p, b):
    with open(p + ".part", "wb") as f: f.write(b)
    os.replace(p + ".part", p)
def wall_name(n): return "Driftline_" + (re.sub(r"[\W_]+", "_", unicodedata.normalize("NFC", say(n, 40))).strip("_")[:40] or "wallpaper")

def main(a):
    if a[:1] == ["pack"]:
        o = clean(json.load(sys.stdin))
        if o: print(MARK + base64.urlsafe_b64encode(zlib.compress(json.dumps(o, ensure_ascii=False, separators=(",", ":")).encode(), 9)).decode().rstrip("="))
    elif a[:1] == ["read"]: print(json.dumps(unpack(sys.stdin.buffer.read(200000).decode("utf-8", "replace")), ensure_ascii=False))
    elif a[:1] == ["get"]:
        try:
            r = row(a[1]); o = unpack(r["code"]) if r else None
            if not o: print("gone"); return
            o.update(id=a[1], name=say(r["title"], 32) or o["name"], by=say(r["by"], 39), likes=int(r["likes"]))
            if r["wall"]: o["file"] = wall_name(r["wall_name"])
            os.makedirs(a[2], exist_ok=True); out = lambda t: print(t, flush=True); out(json.dumps(o, ensure_ascii=False))
            def pic():
                try: p = f"{a[2]}/{a[1]}.jpg"; keep(p, photo(r["shot"], 12000000)[0]); out("pic " + p)
                except (OSError, ValueError): pass
            # шпалеру беремо в кеш, поки людина роздивляється: у її теку вона піде лише після «Застосувати». Наперед лежить щонайбільше одна
            def wall():
                try: b, k = photo(r["wall"], 25000000, lambda n: out(f"p {n}")); keep(f"{a[2]}/{a[1]}-wall{k}", b)
                except (OSError, ValueError): pass
            for f in glob.glob(glob.escape(a[2]) + "/*-wall.*"): os.remove(f)
            l = [threading.Thread(target=f) for f in ([pic, wall] if r["wall"] else [pic])]
            for t in l: t.start()
            for t in l: t.join()
            out("done")
        except (OSError, ValueError, KeyError, TypeError, AttributeError): print("off")
    elif a[:1] == ["wall"]:     # шпалеру в теку людини; своїх файлів не чіпаємо
        try:
            if len(a) > 5 and a[5] and os.path.isfile(a[5]): print("ok" + a[5]); return
            got = next(iter(glob.glob(f"{glob.escape(a[3])}/{a[1]}-wall.*")), None) if word(a[1], r"[a-z0-9-]{1,40}") else None
            r = {"wall": got, "wall_name": a[4][10:]} if got else row(a[1]); p = ""
            if r["wall"]:
                if got: b, k = open(got, "rb").read(), got[got.rindex("."):]
                else: b, k = photo(r["wall"], 25000000)
                d = os.path.expanduser(a[2]); os.makedirs(d, exist_ok=True); n = wall_name(r["wall_name"]); i = 1; p = f"{d}/{n}{k}"
                while os.path.lexists(p) and not (os.path.isfile(p) and open(p, "rb").read(25000001) == b): i += 1; p = f"{d}/{n}_{i}{k}"
                if not os.path.lexists(p): keep(p, b)
                if got: os.remove(got)
            print("ok" + p)
        except (OSError, ValueError, KeyError, TypeError): sys.exit(1)
main(sys.argv[1:])
