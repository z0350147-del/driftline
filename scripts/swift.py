"""Адреси сайтів без довгих пауз. Домашні роутери часом гублять DNS-запити, і кожна втрата це 5 секунд тиші.
Тому: спершу питаємо систему, а як вона мовчить 0,4 с, питаємо ще й 1.1.1.1 та 8.8.8.8 (зашифровано) і беремо, хто встиг.
Знайдене пам'ятаємо пів години, доки ввімкнено комп'ютер. Досить написати import swift."""
import http.client, json, os, queue, socket, ssl, threading, time

_ask = socket.getaddrinfo
_file = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "driftline-hosts.json")
_known = {}


def _load():
    try: _known.update({h: v for h, v in json.load(open(_file)).items() if time.time() - v[1] < 1800})
    except (OSError, ValueError, AttributeError, TypeError, IndexError): pass


def _keep(host, ip):
    _known[host] = [ip, time.time()]
    try:
        tmp = _file + ".%d" % os.getpid()
        with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f: json.dump(_known, f)
        os.replace(tmp, _file)
    except OSError: pass


def _outside(server, path, host):
    c = http.client.HTTPSConnection(server, timeout=4, context=ssl.create_default_context())
    c.request("GET", path + "?name=" + host + "&type=A", headers={"accept": "application/dns-json"})
    return [a["data"] for a in json.loads(c.getresponse().read())["Answer"] if a["type"] == 1]


def getaddrinfo(host, port, family=0, type=0, proto=0, flags=0):
    plain = isinstance(host, str) and "." in host and not host.replace(".", "").isdigit() and ":" not in host and not host.endswith((".local", ".lan", ".home"))
    if not plain or family not in (0, socket.AF_INET): return _ask(host, port, family, type, proto, flags)
    made = lambda ip: [(socket.AF_INET, type or socket.SOCK_STREAM, proto or 6, "", (ip, int(port or 0)))]
    if not _known: _load()
    if host in _known and time.time() - _known[host][1] < 1800: return made(_known[host][0])
    box = queue.Queue()
    def go(name, f):
        try: box.put((name, f(), None))
        except Exception as e: box.put((name, None, e))
    run = lambda *a: threading.Thread(target=go, args=a, daemon=True).start()
    # лише IPv4: через загублену відповідь про IPv6 чекали б так само довго
    run("system", lambda: [x[4][0] for x in _ask(host, port, socket.AF_INET, socket.SOCK_STREAM)])
    left, end, more, why = 1, time.time() + 12, False, None
    while left or not more:
        try: name, ips, e = box.get(timeout=0.4 if not more else max(0.01, end - time.time()))
        except queue.Empty:
            if more: break
            name, ips, e = "", None, None
        if ips:
            _keep(host, ips[0]); return made(ips[0])
        if name: left -= 1; why = e if name == "system" else why
        if not more:
            more = True; left += 2
            run("cf", lambda: _outside("1.1.1.1", "/dns-query", host)); run("gg", lambda: _outside("8.8.8.8", "/resolve", host))
    # IPv6 без IPv4 буває теж
    raise why if isinstance(why, OSError) else socket.gaierror(socket.EAI_AGAIN, "Temporary failure in name resolution")


socket.getaddrinfo = getaddrinfo
