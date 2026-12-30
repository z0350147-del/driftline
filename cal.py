#!/usr/bin/env python3
"""Події з календарів для Driftline: cal.py <файл акаунтів>, завдання приходить у stdin як JSON, відповідь у stdout.
Паролі й таємні адреси лежать лише у файлі акаунтів (0600) і не потрапляють ні в аргументи, ні в повідомлення.
{"do":"sync"} | {"do":"add","kind":"ics|dav","url","user","pass"} | {"do":"drop","id"} | {"do":"put","day","time","text"} | {"do":"del","uid","acc"}"""
import base64, hashlib, ipaddress, json, os, re, sys, uuid
import urllib.error, urllib.parse, urllib.request
import xml.etree.ElementTree as ET
from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo
from dateutil.rrule import rrulestr

FILE = sys.argv[1]
D, C = "{DAV:}", "{urn:ietf:params:xml:ns:caldav}"
BACK, AHEAD, MOST = 31, 365, 1500

class Oops(Exception): pass        # код для інтерфейсу: auth, net, bad, none, http

# ── акаунти ──
def load():
    try: return json.load(open(FILE))
    except (OSError, ValueError): return []
def save(l):
    fd = os.open(FILE + ".new", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f: json.dump(l, f, ensure_ascii=False)
    os.replace(FILE + ".new", FILE)

# ── мережа ──
def near(host):
    if host == "localhost" or host.endswith(".local"): return True
    try: ip = ipaddress.ip_address(host); return ip.is_private or ip.is_loopback
    except ValueError: return False
def check(url):
    u = urllib.parse.urlsplit(url)
    if not u.hostname or u.scheme not in ("http", "https"): raise Oops("bad")
    if u.scheme == "http" and not near(u.hostname): raise Oops("http")     # без шифрування лише вдома
    return u
def kin(a, b):
    """чи можна слати той самий пароль: той самий хост або сусід на кшталт p42-caldav.icloud.com"""
    a, b = urllib.parse.urlsplit(a), urllib.parse.urlsplit(b)
    if a.scheme == "https" and b.scheme != "https": return False
    if a.hostname == b.hostname: return a.port == b.port or a.scheme != b.scheme
    return a.hostname.endswith(".icloud.com") and b.hostname.endswith(".icloud.com")
class Stay(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a): return None
web = urllib.request.build_opener(Stay)
def call(method, url, acc=None, body=None, head={}):
    start = url
    for _ in range(6):
        check(url)
        h = {"User-Agent": "calendar-sync", **head}
        if acc and acc.get("user"):
            if not kin(acc["url"], url): raise Oops("bad")
            h["Authorization"] = "Basic " + base64.b64encode(f"{acc['user']}:{acc['pass']}".encode()).decode()
        try:
            with web.open(urllib.request.Request(url, body, h, method=method), timeout=20) as r:
                data = r.read(20_000_001)
                if len(data) > 20_000_000: raise Oops("bad")
                return data, url
        except urllib.error.HTTPError as e:
            if e.code in (301, 302, 307, 308) and e.headers.get("Location"): url = urllib.parse.urljoin(url, e.headers["Location"]); continue
            if e.code in (401, 403): raise Oops("auth")
            raise Oops("none" if e.code in (404, 405, 410) else "net")
        except (OSError, ValueError): raise Oops("net")
    raise Oops("net")
def dav(method, url, acc, props, depth, extra=None):
    body = extra or f'<d:propfind xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav"><d:prop>{props}</d:prop></d:propfind>'
    data, at = call(method, url, acc, body.encode(), {"Depth": str(depth), "Content-Type": "application/xml; charset=utf-8"})
    if b"<!DOCTYPE" in data or b"<!ENTITY" in data: raise Oops("bad")
    try: return ET.fromstring(data), at
    except ET.ParseError: raise Oops("bad")

def discover(acc):
    """календарі з подіями на сервері CalDAV"""
    def href(tree, name): e = tree.find(f".//{name}/{D}href"); return e.text.strip() if e is not None and e.text else None
    root = acc["url"]; u = urllib.parse.urlsplit(root)
    tries = [root] + ([] if u.path.strip("/") else [urllib.parse.urljoin(root, "/.well-known/caldav")])
    fail = Oops("none")
    for t in tries:
        try:
            x, at = dav("PROPFIND", t, acc, "<d:current-user-principal/><c:calendar-home-set/><d:resourcetype/>", 0)
            home = href(x, C + "calendar-home-set"); me = href(x, D + "current-user-principal")
            if not home and me:
                x2, at = dav("PROPFIND", urllib.parse.urljoin(at, me), acc, "<c:calendar-home-set/>", 0); home = href(x2, C + "calendar-home-set")
            base = urllib.parse.urljoin(at, home) if home else at
            x, at = dav("PROPFIND", base, acc, "<d:resourcetype/><d:displayname/><c:supported-calendar-component-set/><d:current-user-privilege-set/>", 1)
            out = []
            for r in x.iter(D + "response"):
                if r.find(f".//{D}resourcetype/{C}calendar") is None: continue
                kinds = [c.get("name") for c in r.iter(C + "comp")]
                if kinds and "VEVENT" not in kinds: continue
                rights = r.find(f".//{D}current-user-privilege-set")
                can = rights is None or any(rights.find(f".//{D}{p}") is not None for p in ("write", "write-content", "bind", "all"))
                link = urllib.parse.urljoin(at, r.find(D + "href").text.strip())
                out.append({"url": link, "name": (r.findtext(f".//{D}displayname") or "").strip() or link.rstrip("/").split("/")[-1], "write": can})
            if out: return out
        except Oops as e:
            fail = e
            if str(e) == "auth": break
    raise fail

# ── iCalendar ──
def lines(text):
    return re.sub(r"\r?\n[ \t]", "", text).replace("\r\n", "\n").split("\n")
def split(l):
    """ІМ'Я;ПАРАМ=x:значення, двокрапка в лапках не рахується"""
    q = False
    for i, ch in enumerate(l):
        if ch == '"': q = not q
        elif ch == ":" and not q:
            p = re.findall(r'(?:[^;"]|"[^"]*")+', l[:i]) or [""]
            return p[0].upper(), {k.upper(): v.strip('"') for k, _, v in (x.partition("=") for x in p[1:])}, l[i + 1:]
    return "", {}, ""
def plain(s): return re.sub(r"\\(.)", lambda m: " " if m[1] in "nN" else m[1], s)
WIN = {"FLE Standard Time": "Europe/Kyiv", "Central European Standard Time": "Europe/Warsaw", "W. Europe Standard Time": "Europe/Berlin", "Romance Standard Time": "Europe/Paris", "GMT Standard Time": "Europe/London", "Eastern Standard Time": "America/New_York", "Pacific Standard Time": "America/Los_Angeles", "E. Europe Standard Time": "Europe/Chisinau", "Russian Standard Time": "Europe/Moscow", "Turkey Standard Time": "Europe/Istanbul"}
def zone(name):
    if not name: return None
    for n in (name, WIN.get(name, ""), "/".join(name.split("/")[-2:])):
        try:
            if n: return ZoneInfo(n)
        except Exception: pass
    return None
def when(v, p):
    """(дата або час, чи весь день); без поясу час вважаємо місцевим"""
    v = v.strip()
    if p.get("VALUE") == "DATE" or len(v) == 8: return datetime.strptime(v[:8], "%Y%m%d"), True
    t = datetime.strptime(v[:15], "%Y%m%dT%H%M%S")
    return t.replace(tzinfo=timezone.utc if v.endswith("Z") else zone(p.get("TZID"))), False
def span(s):
    m = re.fullmatch(r"([+-]?)P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?", s.strip())
    if not m: return timedelta()
    w, d, h, mi, se = (int(x or 0) for x in m.groups()[1:])
    return timedelta(weeks=w, days=d, hours=h, minutes=mi, seconds=se)
def local(t): return t.astimezone().replace(tzinfo=None) if t.tzinfo else t
def events(text):
    out, cur, deep = [], None, 0
    for l in lines(text):
        up = l.strip().upper()
        if up == "BEGIN:VEVENT": cur, deep = {"EXDATE": [], "RDATE": []}, 0; continue
        if cur is None: continue
        if up.startswith("BEGIN:"): deep += 1; continue
        if up == "END:VEVENT": out.append(cur); cur = None; continue
        if up.startswith("END:"): deep -= 1; continue
        if deep: continue           # нагадування всередині події
        n, p, v = split(l)
        if n in ("EXDATE", "RDATE"): cur[n] += [(x, p) for x in v.split(",") if x]
        elif n and n not in cur: cur[n] = (v, p)
    return out
def expand(text, a, b):
    """події з повторами в проміжку [a, b), місцевий час"""
    evs = [e for e in events(text) if "DTSTART" in e]
    moved = {}
    for e in evs:
        if "RECURRENCE-ID" in e:
            try: moved.setdefault(e.get("UID", ("",))[0], set()).add(local(when(*e["RECURRENCE-ID"])[0]))
            except ValueError: pass
    out = []
    for e in evs:
        try:
            if e.get("STATUS", ("",))[0].upper() == "CANCELLED": continue
            uid = e.get("UID", ("",))[0]; s, allday = when(*e["DTSTART"])
            if "DTEND" in e: dur = local(when(*e["DTEND"])[0]) - local(s)
            elif "DURATION" in e: dur = span(e["DURATION"][0])
            else: dur = timedelta(days=1) if allday else timedelta()
            name = plain(e.get("SUMMARY", ("",))[0]).strip()
            skip = {local(when(x, p)[0]) for x, p in e["EXDATE"]} | (moved.get(uid, set()) if "RECURRENCE-ID" not in e else set())
            if "RRULE" in e and "RECURRENCE-ID" not in e:
                rule = e["RRULE"][0]
                # dateutil хоче UNTIL того ж виду, що й початок
                m = re.search(r"UNTIL=(\d{8})(T\d{6})?(Z?)", rule)
                if m:
                    t = datetime.strptime(m[1] + (m[2] or "T235959"), "%Y%m%dT%H%M%S")
                    if s.tzinfo: t = (t.replace(tzinfo=timezone.utc) if m[3] else t.replace(tzinfo=s.tzinfo)).astimezone(timezone.utc)
                    rule = rule.replace(m[0], "UNTIL=" + t.strftime("%Y%m%dT%H%M%S") + ("Z" if s.tzinfo else ""))
                r = rrulestr(rule, dtstart=s); lo, hi = a - dur - timedelta(days=1), b + timedelta(days=1)
                if s.tzinfo: lo, hi = lo.astimezone(), hi.astimezone()
                starts = []
                for x in r.xafter(lo, inc=True):
                    if x > hi or len(starts) >= 800: break
                    starts.append(x)
            else: starts = [s]
            starts += [when(x, p)[0] for x, p in e["RDATE"] if p.get("VALUE") != "PERIOD"]
            for x in {local(x) for x in starts} - skip:
                # зустріч за північ лишається в одному дні
                if x >= b or x + max(dur, timedelta(minutes=1)) <= a: continue
                # подія на кілька днів видна кожного дня
                days = max(1, min(60, (dur.days if allday else (x + dur - timedelta(seconds=1)).date().toordinal() - x.date().toordinal() + 1 if dur >= timedelta(days=1) else 1)))
                for i in range(days):
                    d = x.date() + timedelta(days=i)
                    if a.date() <= d < b.date():
                        out.append({"uid": uid, "day": d.isoformat(), "time": "" if allday or i else x.strftime("%H:%M"), "text": name[:200], "first": i == 0})
        except (ValueError, KeyError, OverflowError, TypeError): continue    # одна зламана подія не ховає решту
    return out

# ── завдання ──
def window():
    t = datetime.combine(date.today(), time())
    return t - timedelta(days=BACK), t + timedelta(days=AHEAD)
def fetch(acc):
    a, b = window(); out = []
    if acc["kind"] == "ics":
        text = call("GET", acc["url"])[0].decode("utf-8", "replace")
        if "BEGIN:VCALENDAR" not in text: raise Oops("bad")
        out = expand(text, a, b)
    else:
        utc = lambda t: t.astimezone(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        q = f'<c:calendar-query xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav"><d:prop><c:calendar-data/></d:prop><c:filter><c:comp-filter name="VCALENDAR"><c:comp-filter name="VEVENT"><c:time-range start="{utc(a)}" end="{utc(b)}"/></c:comp-filter></c:comp-filter></c:filter></c:calendar-query>'
        for c in acc["cals"]:
            x, _ = dav("REPORT", c["url"], acc, "", 1, q)
            for t in x.iter(C + "calendar-data"): out += expand(t.text or "", a, b)
    for e in out: e["acc"] = acc["id"]; e["mine"] = acc["kind"] == "dav" and e["uid"].startswith("driftline-")
    return out
def public(l): return [{"id": a["id"], "kind": a["kind"], "name": a["name"], "write": any(c["write"] for c in a.get("cals", []))} for a in l]
def esc(s): return re.sub(r"([\\;,])", r"\\\1", s).replace("\n", "\\n")
def fold(l):
    out, cur = [], b""
    for ch in l:
        c = ch.encode()
        if len(cur) + len(c) > 73: out.append(cur); cur = b" "
        cur += c
    return b"\r\n".join(out + [cur])
def main():
    job = json.load(sys.stdin); accs = load(); do = job["do"]; ans = {}
    if do == "add":
        url = job["url"].strip().replace("webcal://", "https://", 1)
        if "://" not in url: url = "https://" + url
        check(url)
        acc = {"id": hashlib.sha256((url + job.get("user", "")).encode()).hexdigest()[:10], "kind": job["kind"], "url": url}
        if acc["kind"] == "dav":
            acc |= {"user": job["user"].strip(), "pass": job["pass"].strip()}
            acc["cals"] = discover(acc); acc["name"] = acc["user"]
        else:
            text = call("GET", url)[0].decode("utf-8", "replace")
            if "BEGIN:VCALENDAR" not in text: raise Oops("bad")
            name = next((split(l)[2] for l in lines(text)[:60] if l.upper().startswith("X-WR-CALNAME")), "")
            acc["name"] = plain(name).strip() or urllib.parse.urlsplit(url).hostname
        accs = [a for a in accs if a["id"] != acc["id"]] + [acc]; save(accs)
    elif do == "drop":
        accs = [a for a in accs if a["id"] != job["id"]]; save(accs)
    elif do in ("put", "del"):
        if do == "put": acc = next((a for a in accs if any(c["write"] for c in a.get("cals", []))), None)
        else: acc = next((a for a in accs if a["id"] == job["acc"] and a["kind"] == "dav"), None)
        if not acc: raise Oops("none")
        if do == "put":
            uid = "driftline-" + str(uuid.uuid4()); d = job["day"].replace("-", "")
            if job["time"]:
                s = datetime.strptime(d + job["time"], "%Y%m%d%H:%M").astimezone(timezone.utc)
                at = ["DTSTART:" + s.strftime("%Y%m%dT%H%M%SZ"), "DTEND:" + (s + timedelta(hours=1)).strftime("%Y%m%dT%H%M%SZ")]
            else: at = ["DTSTART;VALUE=DATE:" + d, "DTEND;VALUE=DATE:" + (datetime.strptime(d, "%Y%m%d") + timedelta(days=1)).strftime("%Y%m%d")]
            l = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Driftline//UK", "BEGIN:VEVENT", "UID:" + uid, "DTSTAMP:" + datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ"), *at, "SUMMARY:" + esc(job["text"]), "END:VEVENT", "END:VCALENDAR", ""]
            cal = next(c for c in acc["cals"] if c["write"])
            call("PUT", urllib.parse.urljoin(cal["url"].rstrip("/") + "/", uid + ".ics"), acc, b"\r\n".join(fold(x) for x in l), {"Content-Type": "text/calendar; charset=utf-8", "If-None-Match": "*"})
        else:
            # чужих подій не видаляємо ніколи, лише створені тут
            if not re.fullmatch(r"driftline-[0-9a-f-]{36}", job["uid"]): raise Oops("bad")
            for c in acc["cals"]:
                try: call("DELETE", urllib.parse.urljoin(c["url"].rstrip("/") + "/", job["uid"] + ".ics"), acc); break
                except Oops as e:
                    if str(e) != "none": raise
    # відповідь завжди з подіями; акаунт, що не відповів, лишає старі
    items, bad = [], {}
    for a in accs:
        try: items += fetch(a)
        except Oops as e: bad[a["id"]] = str(e)
    items.sort(key=lambda e: (e["day"], e["time"] or "99"))
    # сотні щоденних повторів не мають витіснити найближче
    t = (date.today() - timedelta(days=1)).isoformat()
    ans = {"ok": True, "accounts": public(accs), "bad": bad, "items": ([e for e in items if e["day"] >= t] + [e for e in items if e["day"] < t])[:MOST]}
    print(json.dumps(ans, ensure_ascii=False))
try: main()
except Oops as e: print(json.dumps({"ok": False, "error": str(e)}))
except Exception as e: print(json.dumps({"ok": False, "error": "bad"})); print(type(e).__name__, file=sys.stderr)
