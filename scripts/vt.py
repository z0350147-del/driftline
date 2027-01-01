#!/usr/bin/env python3
"""Термінал для віджета: запускає програму у справжньому pty, розбирає її вивід і віддає готові рядки.
vt.py СТОВПЦІ РЯДКИ КОМАНДА…
stdin, рядки JSON: {"t": "текст"}, {"k": "Up"}, {"size": [c, r]}, {"wheel": ±n}, {"hush": true|false, "stop": чи спиняти й програму}, {"paste": "…"}
stdout, рядки JSON: {"rows": {"номер": ["розмітка", [[x, ширина, колір тла]]]}, "cur": [x, y, видно], "title": "…"} і наприкінці {"end": код}.
Кольори: «@f» текст, «@b» тло, «@0»…«@15» палітра, решта #rrggbb: справжні відтінки підставляє віджет із теми."""
import codecs, collections, errno, fcntl, html, json, os, pty, re, select, signal, struct, sys, termios, time, unicodedata
sys.dont_write_bytecode = True

KEYS = {"Up": "A", "Down": "B", "Right": "C", "Left": "D", "Home": "H", "End": "F"}
MORE = {"Insert": "\x1b[2~", "Delete": "\x1b[3~", "PgUp": "\x1b[5~", "PgDown": "\x1b[6~", "BackTab": "\x1b[Z", "F1": "\x1bOP", "F2": "\x1bOQ", "F3": "\x1bOR", "F4": "\x1bOS",
        "F5": "\x1b[15~", "F6": "\x1b[17~", "F7": "\x1b[18~", "F8": "\x1b[19~", "F9": "\x1b[20~", "F10": "\x1b[21~", "F11": "\x1b[23~", "F12": "\x1b[24~"}
LINES = dict(zip("`afgjklmnopqrstuvwxyz{|}~", "◆▒°±┘┐┌└┼⎺⎻─⎼⎽├┤┴┬│≤≥π≠£·"))
PLAIN = ("@f", "", False, False, False, False)          # колір, тло, жирний, навиворіт, курсив, підкреслений
VOID = (" ", PLAIN)


def wide(c):
    if c < "\u1100": return 0 if unicodedata.combining(c) else 1
    if unicodedata.combining(c) or c in "\u200b\u200d\ufe0f\ufe0e": return 0
    return 2 if unicodedata.east_asian_width(c) in "WF" else 1


def shade(n):
    if n < 16: return "@%d" % n
    if n < 232: n -= 16; return "#%02x%02x%02x" % tuple(0 if v == 0 else 55 + v * 40 for v in (n // 36, n // 6 % 6, n % 6))
    return "#%02x%02x%02x" % ((8 + (n - 232) * 10,) * 3)


class Screen:
    def __init__(s, c, r):
        s.c, s.r = c, r; s.reply = lambda b: None; s.title = ""; s.tail = ""
        s.reset()

    def reset(s):
        s.rows = [[VOID] * s.c for _ in range(s.r)]; s.x = s.y = 0; s.pen = PLAIN; s.top, s.bot = 0, s.r - 1
        s.saved = (0, 0, PLAIN); s.other = None; s.seen = True; s.app = s.wrap = s.paste = False; s.auto = True; s.draw = s.line = False; s.past = collections.deque(maxlen=1500); s.last = " "

    def size(s, c, r):
        while len(s.rows) > r and s.y >= r and not s.other: s.past.append(s.rows.pop(0)); s.y -= 1
        s.rows = s.rows[:r] + [[VOID] * c for _ in range(r - len(s.rows))]
        for g in [s.rows] + ([s.other[0]] if s.other else []):
            for i, l in enumerate(g): g[i] = (l + [VOID] * c)[:c]
        if s.other: o = s.other[0][:r]; s.other = (o + [[VOID] * c for _ in range(r - len(o))], *s.other[1:])
        s.c, s.r = c, r; s.top, s.bot = 0, r - 1; s.x = min(s.x, c - 1); s.y = min(s.y, r - 1); s.wrap = False

    def gap(s): return (" ", ("@f", s.pen[1], False, False, False, False)) if s.pen[1] else VOID
    def up(s, n=1, a=None):
        a = s.top if a is None else a
        for _ in range(min(n, s.r)):
            l = s.rows.pop(a)
            if a == 0 and not s.other and s.top == 0: s.past.append(l)
            s.rows.insert(s.bot, [s.gap()] * s.c)
    def down(s, n=1, a=None):
        for _ in range(min(n, s.r)): s.rows.pop(s.bot); s.rows.insert(s.top if a is None else a, [s.gap()] * s.c)
    def feed(s):
        if s.y == s.bot: s.up()
        elif s.y < s.r - 1: s.y += 1

    def put(s, c):
        w = wide(c)
        if w == 0:
            x = s.x if s.wrap else s.x - 1
            if x >= 0: t, p = s.rows[s.y][x]; s.rows[s.y][x] = (t + c if len(t) < 8 else t, p)
            return
        if s.wrap or s.x + w > s.c:
            if s.auto: s.x = 0; s.feed()
            else: s.x = s.c - w
            s.wrap = False
        if s.draw: c = LINES.get(c, c)
        l = s.rows[s.y]; l[s.x] = (c, s.pen); s.last = c
        if w == 2 and s.x + 1 < s.c: l[s.x + 1] = ("", s.pen)
        s.x += w
        if s.x >= s.c: s.x = s.c - 1; s.wrap = True

    TOKEN = re.compile(r"\x1b\[([0-9;:?<=>!]*)([ -/]*)([@-~])|\x1b\]([^\x07\x1b]*)(?:\x07|\x1b\\)|\x1b[PX^_](?:[^\x1b]|\x1b(?!\\))*\x1b\\|\x1b([()*+#% ])(.)|\x1b([^\[\]PX^_()*+#% ])|([\x00-\x1a\x1c-\x1f\x7f])|([^\x00-\x1f\x7f]+)", re.S)

    def write(s, t):
        t = s.tail + t; s.tail = ""; i = 0
        while i < len(t):
            m = s.TOKEN.match(t, i)
            if not m:
                # послідовність ще не дійшла до кінця
                if len(t) - i < 65536: s.tail = t[i:]; return
                i += 1; continue
            i = m.end(); a, _, f, osc, g, gc, e, ctl, txt = m.groups()
            if txt: [s.put(c) for c in txt]
            elif ctl: s.ctl(ctl)
            elif f: s.csi(a, f) if not m.group(2) else None
            elif osc is not None:
                if osc[:2] in ("0;", "2;"): s.title = osc[2:82]
                elif osc.startswith(("10;?", "11;?")): s.reply(b"\x1b]%s;rgb:%s\x1b\\" % (osc[:2].encode(), b"ffff/ffff/ffff" if osc[1] == "0" else b"1010/1010/1010"))
            elif g == "(": s.draw = gc == "0"
            elif e: s.esc(e)

    def ctl(s, c):
        if c == "\r": s.x = 0; s.wrap = False
        elif c in "\n\v\f": s.feed(); s.wrap = False
        elif c == "\b": s.x = max(0, s.x - 1); s.wrap = False
        elif c == "\t": s.x = min(s.c - 1, (s.x // 8 + 1) * 8)

    def esc(s, e):
        if e == "7": s.saved = (s.x, s.y, s.pen)
        elif e == "8": s.x, s.y, s.pen = s.saved; s.x = min(s.x, s.c - 1); s.y = min(s.y, s.r - 1); s.wrap = False
        elif e == "D": s.feed()
        elif e == "E": s.x = 0; s.feed()
        elif e == "M": s.down() if s.y == s.top else setattr(s, "y", max(0, s.y - 1))
        elif e == "c": s.reset()

    def csi(s, a, f):
        mark = a[:1] if a[:1] in "?<=>!" else ""; a = a[len(mark):] if mark else a
        if f == "m": return None if mark else s.sgr(a)
        p = [min(int(v), 9999) if v.isdigit() else 0 for v in a.split(";")]; n = p[0] or 1; q = p[1] if len(p) > 1 else 0
        if mark == "?":
            if f in "hl":
                on = f == "h"
                for v in p:
                    if v == 25: s.seen = on
                    elif v == 1: s.app = on
                    elif v == 7: s.auto = on
                    elif v == 2004: s.paste = on
                    elif v in (47, 1047, 1049):
                        if on and not s.other: s.other = (s.rows, s.x, s.y, s.pen); s.rows = [[VOID] * s.c for _ in range(s.r)]; s.top, s.bot = 0, s.r - 1
                        elif not on and s.other: s.rows, s.x, s.y, s.pen = s.other; s.other = None; s.top, s.bot = 0, s.r - 1; s.x = min(s.x, s.c - 1); s.y = min(s.y, s.r - 1)
            return
        if mark:
            if f == "c" and mark == ">": s.reply(b"\x1b[>0;10;1c")
            return
        if f not in "mnc": s.wrap = False
        l = s.rows[s.y]
        if f == "A": s.y = max(s.top if s.y >= s.top else 0, s.y - n)
        elif f in "Be": s.y = min(s.bot if s.y <= s.bot else s.r - 1, s.y + n)
        elif f in "Ca": s.x = min(s.c - 1, s.x + n)
        elif f == "D": s.x = max(0, s.x - n)
        elif f == "E": s.x = 0; s.y = min(s.r - 1, s.y + n)
        elif f == "F": s.x = 0; s.y = max(0, s.y - n)
        elif f in "G`": s.x = min(s.c, n) - 1
        elif f == "d": s.y = min(s.r, n) - 1
        elif f in "Hf": s.y = min(s.r, n) - 1; s.x = min(s.c, q or 1) - 1
        elif f == "J":
            g = s.gap(); k = p[0]
            if k == 0: l[s.x:] = [g] * (s.c - s.x); s.rows[s.y + 1:] = [[g] * s.c for _ in range(s.r - s.y - 1)]
            elif k == 1: l[:s.x + 1] = [g] * (s.x + 1); s.rows[:s.y] = [[g] * s.c for _ in range(s.y)]
            elif k == 2: s.rows[:] = [[g] * s.c for _ in range(s.r)]
            elif k == 3: s.past.clear()
        elif f == "K":
            g = s.gap(); k = p[0]
            if k == 0: l[s.x:] = [g] * (s.c - s.x)
            elif k == 1: l[:s.x + 1] = [g] * (s.x + 1)
            else: l[:] = [g] * s.c
        elif f == "P": n = min(n, s.c - s.x); del l[s.x:s.x + n]; l += [s.gap()] * n
        elif f == "@": l[s.x:s.x] = [s.gap()] * min(n, s.c); del l[s.c:]
        elif f == "X": n = min(n, s.c - s.x); l[s.x:s.x + n] = [s.gap()] * n
        elif f == "L" and s.top <= s.y <= s.bot: s.down(n, s.y)
        elif f == "M" and s.top <= s.y <= s.bot:
            for _ in range(min(n, s.bot - s.y + 1)): s.rows.pop(s.y); s.rows.insert(s.bot, [s.gap()] * s.c)
        elif f == "S": s.up(n)
        elif f == "T": s.down(n)
        elif f == "b": [s.put(s.last) for _ in range(min(n, s.c * s.r))]
        elif f == "r":
            a, b = n - 1, min(s.r, q or s.r) - 1
            if a < b: s.top, s.bot = a, b; s.x = s.y = 0
        elif f == "s": s.saved = (s.x, s.y, s.pen)
        elif f == "u": s.esc("8")
        elif f == "n": s.reply(b"\x1b[0n" if p[0] == 5 else b"\x1b[%d;%dR" % (s.y + 1, s.x + 1) if p[0] == 6 else b"")
        elif f == "c": s.reply(b"\x1b[?62;22c")

    def sgr(s, a):
        fg, bg, bold, inv, it, un = s.pen
        v = [int(x) if x.isdigit() else 0 for x in re.split("[;:]", a)] if a else [0]; i = 0
        while i < len(v):
            n = v[i]; i += 1
            if n == 0: fg, bg, bold, inv, it, un = PLAIN
            elif n == 1: bold = True
            elif n == 2: fg = "@8" if fg == "@f" else fg
            elif n == 22: bold = False; fg = "@f" if fg == "@8" else fg
            elif n == 3: it = True
            elif n == 23: it = False
            elif n == 4: un = True
            elif n == 24: un = False
            elif n == 7: inv = True
            elif n == 27: inv = False
            elif 30 <= n < 38: fg = "@%d" % (n - 30)
            elif 90 <= n < 98: fg = "@%d" % (n - 82)
            elif 40 <= n < 48: bg = "@%d" % (n - 40)
            elif 100 <= n < 108: bg = "@%d" % (n - 92)
            elif n == 39: fg = "@f"
            elif n == 49: bg = ""
            elif n in (38, 48):
                k = None
                if v[i:i + 1] == [5] and i + 1 < len(v): k = shade(min(255, v[i + 1])); i += 2
                elif v[i:i + 1] == [2] and i + 3 < len(v): k = "#%02x%02x%02x" % tuple(min(255, c) for c in v[i + 1:i + 4]); i += 4
                if k and n == 38: fg = k
                elif k: bg = k
        s.pen = (fg, bg, bold, inv, it, un)


def paint(row):
    """Рядок екрана → розмітка для QML і прямокутники тла."""
    out, back, x, i = [], [], 0, 0
    while i < len(row):
        p = row[i][1]; j = i
        while j < len(row) and row[j][1] == p: j += 1
        t = "".join(c for c, _ in row[i:j]); fg, bg, bold, inv, it, un = p
        if inv: fg, bg = bg or "@b", fg
        if bg: back.append([i, j - i, bg])
        h = html.escape(t).replace(" ", "&nbsp;")
        if un: h = "<u>" + h + "</u>"
        if it: h = "<i>" + h + "</i>"
        if bold: h = "<b>" + h + "</b>"
        out.append(h if fg == "@f" else '<font color="%s">%s</font>' % (fg, h)); i = j
    s = "".join(out)
    while s.endswith("&nbsp;"): s = s[:-6]
    return [s, back]


def main():
    c, r = max(2, int(sys.argv[1])), max(1, int(sys.argv[2])); cmd = sys.argv[3:] or [os.environ.get("SHELL") or "/bin/sh"]
    pid, fd = pty.fork()
    if pid == 0:
        env = {k: v for k, v in os.environ.items() if not k.startswith(("KITTY_", "QS_", "QT_", "ALACRITTY_")) and k not in ("LD_PRELOAD", "TERM_PROGRAM", "TERMINFO")}
        env.update(TERM="xterm-256color", COLORTERM="truecolor", COLUMNS="", LINES="", DRIFTLINE_WIDGET="1"); env.pop("COLUMNS"); env.pop("LINES")
        os.chdir(os.path.expanduser("~"))
        try: os.execvpe(cmd[0], cmd, env)
        except OSError: os._exit(127)
    def fit(c, r): fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", r, c, 0, 0))
    fit(c, r); scr = Screen(c, r); send = bytearray(); scr.reply = send.extend
    fcntl.fcntl(fd, fcntl.F_SETFL, fcntl.fcntl(fd, fcntl.F_GETFL) | os.O_NONBLOCK)
    dec = codecs.getincrementaldecoder("utf-8")("replace"); shown, state = {}, None; back = 0; hush = stop = False; dirty = True; drawn = 0; buf = b""; alive = True
    def out(o): sys.stdout.write(json.dumps(o, ensure_ascii=False, separators=(",", ":")) + "\n"); sys.stdout.flush()
    def view():
        nonlocal shown, state
        k = min(back, len(scr.past)); rows = (list(scr.past)[len(scr.past) - k:] + scr.rows)[:scr.r] if k else scr.rows; new = {}
        for i, l in enumerate(rows):
            p = paint(l)
            if shown.get(i) != p: shown[i] = p; new[i] = p
        now = [scr.x, scr.y + k, scr.seen and scr.y + k < scr.r, scr.title, scr.r]
        if new or now != state: state = now; out({"rows": new, "cur": now[:3], "title": scr.title, "n": scr.r})
    def order(o):
        nonlocal back, hush, stop, dirty
        if "t" in o: send.extend(str(o["t"]).encode()); back = 0
        elif "paste" in o:
            t = str(o["paste"]).replace("\r\n", "\r").replace("\n", "\r").replace("\x1b", "").encode(); send.extend(b"\x1b[200~" + t + b"\x1b[201~" if scr.paste else t); back = 0
        elif "k" in o:
            k = o["k"]; send.extend((("\x1bO" if scr.app else "\x1b[") + KEYS[k] if k in KEYS else MORE.get(k, "")).encode()); back = 0
        elif "size" in o:
            a, b = max(2, int(o["size"][0])), max(1, int(o["size"][1]))
            if (a, b) != (scr.c, scr.r): scr.size(a, b); fit(a, b); shown.clear(); back = 0
        elif "wheel" in o:
            n = int(o["wheel"])
            if scr.other: send.extend((("\x1bO" if scr.app else "\x1b[") + ("A" if n > 0 else "B")).encode() * min(9, abs(n)))
            else: back = max(0, min(len(scr.past), back + n))
        elif "hush" in o: hush = bool(o["hush"]); stop = hush and bool(o.get("stop"))
        dirty = True
    while alive:
        # поки стіл закритий вікнами, не малюємо; дощ і музику ще й не читаємо, тоді вони завмирають. Монітор так не можна: btop від цього падає
        now = time.monotonic(); wait = 0.033 - (now - drawn) if dirty and not hush else 30
        if dirty and not hush and wait <= 0: view(); dirty = False; drawn = now; wait = 30
        rd, wr, _ = select.select(([] if stop else [fd]) + [0], [fd] if send else [], [], max(0, wait))
        if 0 in rd:
            b = os.read(0, 65536)
            if not b: break
            buf += b
            while b"\n" in buf:
                l, buf = buf.split(b"\n", 1)
                try: order(json.loads(l))
                except (ValueError, KeyError, TypeError, IndexError): pass
        if wr:
            try: del send[:os.write(fd, bytes(send[:4096]))]
            except BlockingIOError: pass
            except OSError: alive = False
        if fd in rd:
            try: b = os.read(fd, 65536)
            except BlockingIOError: continue
            except OSError: b = b""
            if not b: alive = False
            else: scr.write(dec.decode(b)); dirty = True
    if not hush:
        try: view()
        except OSError: pass
    code = 0
    try:
        os.kill(pid, signal.SIGHUP) if alive else None
        for _ in range(20):
            p, st = os.waitpid(pid, os.WNOHANG)
            if p: code = os.waitstatus_to_exitcode(st); break
            time.sleep(0.02)
        else: os.killpg(pid, signal.SIGKILL)
    except OSError: pass
    try: out({"end": code})
    except OSError: pass


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *a: sys.exit(0))
    try: main()
    except (KeyboardInterrupt, BrokenPipeError): pass
