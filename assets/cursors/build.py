#!/usr/bin/env python3
# build.py [назва ...]: малює курсори Driftline у <назва>.tar.xz і картинки до них. Потрібні rsvg-convert, magick, tar, xz
import math, os, shutil, struct, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
import sys
ROUND="M7 5.5L7 23.2L11.7 18.9L18.3 18.6Z"
TAIL="M6 4.5L6 22.4L10.2 18.6L13 24.8L16 23.5L13.3 17.4L18.8 17Z"
SLIM="M6 4.5L10.6 23L13.8 15.9L21 12.8Z"
BASE=dict(ink="#1b1526",rim="#f6f1ff",glow="#b79bff",arrow=ROUND,aw=2.6,rw=2.8,k=1,sh=.28,see=0,halo="",defs="",bits=False)
G=lambda a,b:f'<defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="6" y1="5" x2="24" y2="27"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient></defs>'
STYLES={
 "dark":{}, "white":dict(ink="#ffffff",rim="#1d1a26",glow="#7c5cff"),
 "classic":dict(ink="#000000",rim="#ffffff",glow="#5aa9ff",arrow=TAIL,aw=.5,rw=2.4),
 "slim":dict(ink="#15151b",rim="#ffffff",glow="#ff9f5a",arrow=SLIM,aw=1.6,rw=2.2,k=.86),
 "violet":dict(ink="#8a5cff",rim="#ffffff",glow="#ffd166"),
 "wave":dict(ink="url(#g)",rim="#ffffff",glow="#ffffff",defs=G("#35e0ff","#2f6bff")),
 "sunset":dict(ink="url(#g)",rim="#2a1230",glow="#fff0d0",defs=G("#ffc35a","#ff4f8b"),arrow=SLIM,aw=2.4,rw=2.4),
 "neon":dict(ink="#0a0d12",rim="#36f1cd",glow="#36f1cd",halo="#36f1cd",rw=2,sh=0),
 "glass":dict(ink="#ffffff",rim="#ffffff",glow="#5f7bd6",see=.32,rw=2.4,sh=.42),
 "candy":dict(ink="#ffb3d1",rim="#5a2340",glow="#ffffff",aw=4.4,k=1.12,rw=2.4),
}
if len(sys.argv) != 2:
    for k in sys.argv[1:] or STYLES: subprocess.run([sys.executable, __file__, k], check=True)
    sys.exit()
key=sys.argv[1]; S={**BASE,**STYLES[key]}; home=os.path.dirname(os.path.realpath(__file__)); here=tempfile.mkdtemp(); NAME="Driftline-"+key
out=f"{here}/{NAME}/cursors"; os.makedirs(out,exist_ok=True); INK,RIM,GLOW=S["ink"],S["rim"],S["glow"]
L = lambda x1, y1, x2, y2, w: ("l", x1, y1, x2, y2, w)          # риска: кінці, товщина
P = lambda d, w=2: ("p", d, w)                                    # заповнена фігура із заокругленням
def shape(s, color, grow):
    if s[0] == "l": return f'<path d="M{s[1]} {s[2]}L{s[3]} {s[4]}" stroke="{color}" stroke-width="{s[5] + grow}" stroke-linecap="round" fill="none"/>'
    return f'<path d="{s[1]}" stroke="{color}" fill="{color}" stroke-width="{s[2] + grow}" stroke-linejoin="round"/>'
def svg(shapes, extra=""):
    shapes=[("l",*x[1:5],x[5]*S["k"]) if x[0]=="l" else x for x in shapes]
    d=lambda c,g:"".join(shape(x,c,g) for x in shapes)
    o='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"'+(' shape-rendering="crispEdges"' if S["bits"] else '')+'>'+S["defs"]
    cut=f'<mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="32" height="32"><rect width="32" height="32" fill="#fff"/>{d("#000",0)}</mask>' if S["see"] else ""
    a=' mask="url(#m)"' if S["see"] else ""
    o+=cut
    if S["halo"]: o+="".join(f'<g opacity=".13">{d(S["halo"],S["rw"]+q)}</g>' for q in (1.5,3,4.5))
    if S["sh"]: o+=f'<g{a}><g opacity="{S["sh"]}" transform="translate(.5 1.1)">{d("#000",S["rw"]+.8)}</g></g>'
    o+=f'<g{a}>{d(RIM,S["rw"])}</g>'
    return o+(f'<g opacity="{S["see"]}">{d(INK,0)}</g>' if S["see"] else d(INK,0))+extra+"</svg>"
def ring(cx, cy, r, a, w=3.2):
    c = 2 * math.pi * r; k = 0.5 - 0.5 * math.cos(math.radians(a)); on = c * (0.18 + 0.42 * k)
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{RIM}" stroke-width="{w + 2.4}"/><circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{INK}" stroke-width="{w}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{GLOW}" stroke-width="{w - .6}" stroke-linecap="round" stroke-dasharray="{on:.2f} {c:.2f}" transform="rotate({a * 2 - 90} {cx} {cy})"/>')
ARROW = P(S["arrow"], S["aw"])
PALM = P("M12 18L25 18L25 23Q24.5 27 20.5 27L16.5 27Q14 27 12.4 24.4Z", 3)
hand = lambda top, rest: [L(13.2, top, 13.2, 19, 3.6), L(17.2, rest, 17.2, 19, 3.6), L(21.2, rest + .6, 21.2, 19, 3.6), L(24.9, rest + 2, 24.9, 20, 3.2), L(8.8, 17.6, 12.6, 22.4, 3.4), PALM]
def arrows(a, h=4):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); q = lambda x, y: (round(16 + x * c - y * s, 2), round(16 + x * s + y * c, 2)); r = [L(*q(-9, 0), *q(9, 0), 2.6)]
    for d in (1, -1): r += [L(*q(9 * d, 0), *q((9 - h) * d, -h), 2.6), L(*q(9 * d, 0), *q((9 - h) * d, h), 2.6)]
    return r
badge = lambda inner: f'<circle cx="23" cy="24" r="6" fill="{RIM}"/><circle cx="23" cy="24" r="4.9" fill="{GLOW}"/><path d="{inner}" stroke="{BASE["ink"]}" stroke-width="1.7" stroke-linecap="round" fill="none"/>'
N = 24
SET = { # назва: (гаряча точка, кадри, інші імена)
    "default": ((6, 4.5), [svg([ARROW])], "left_ptr arrow top_left_arrow context-menu"),
    "pointer": ((13, 5), [svg(hand(7.5, 14))], "hand1 hand2 pointing_hand"),
    "grab": ((16, 16), [svg(hand(9.5, 8.8))], "openhand"), "grabbing": ((16, 16), [svg(hand(14.6, 14))], "closedhand dnd-none dnd-move"),
    "text": ((16, 16), [svg([L(16, 7.5, 16, 24.5, 1.6), L(13.8, 7.5, 18.2, 7.5, 1.6), L(13.8, 24.5, 18.2, 24.5, 1.6)])], "xterm ibeam"),
    "vertical-text": ((16, 16), [svg([L(7.5, 16, 24.5, 16, 1.6), L(7.5, 13.8, 7.5, 18.2, 1.6), L(24.5, 13.8, 24.5, 18.2, 1.6)])], ""),
    "crosshair": ((16, 16), [svg([L(16, 6, 16, 12.5, 2.2), L(16, 19.5, 16, 26, 2.2), L(6, 16, 12.5, 16, 2.2), L(19.5, 16, 26, 16, 2.2)])], "cross tcross cell"),
    "wait": ((16, 16), [svg([], ring(16, 16, 9, i * 360 / N)) for i in range(N)], "watch"),
    "progress": ((6, 4.5), [svg([ARROW], ring(23.5, 24, 4.4, i * 360 / N, 2.6)) for i in range(N)], "left_ptr_watch half-busy"),
    "move": ((16, 16), [svg(arrows(0, 2.6) + arrows(90, 2.6))], "all-scroll fleur size_all"),
    "ew-resize": ((16, 16), [svg(arrows(0))], "e-resize w-resize col-resize sb_h_double_arrow left_side right_side size_hor split_h h_double_arrow"),
    "ns-resize": ((16, 16), [svg(arrows(90))], "n-resize s-resize row-resize sb_v_double_arrow top_side bottom_side size_ver split_v v_double_arrow"),
    "nwse-resize": ((16, 16), [svg(arrows(45))], "nw-resize se-resize top_left_corner bottom_right_corner size_fdiag"),
    "nesw-resize": ((16, 16), [svg(arrows(-45))], "ne-resize sw-resize top_right_corner bottom_left_corner size_bdiag"),
    "not-allowed": ((16, 16), [svg([], f'<circle cx="16" cy="16" r="8.6" fill="none" stroke="{RIM}" stroke-width="6"/><path d="M10 10L22 22" stroke="{RIM}" stroke-width="6"/><circle cx="16" cy="16" r="8.6" fill="none" stroke="#e0566b" stroke-width="3.2"/><path d="M10 10L22 22" stroke="#e0566b" stroke-width="3.2"/>')], "crossed_circle forbidden no-drop dnd-no-drop circle"),
    "copy": ((6, 4.5), [svg([ARROW], badge("M20.6 24H25.4M23 21.6V26.4"))], "dnd-copy"), "alias": ((6, 4.5), [svg([ARROW], badge("M21 26L25 22M22 22H25V25"))], "link dnd-link"),
    "help": ((6, 4.5), [svg([ARROW], badge("M21.6 22.8Q21.8 21.4 23.1 21.4Q24.6 21.5 24.5 22.8Q24.3 23.8 23 24.4M23 26.6V26.7"))], "question_arrow whats_this"),
    "zoom-in": ((14, 14), [svg([L(19.5, 19.5, 25, 25, 3.2)], f'<circle cx="14" cy="14" r="7" fill="{RIM}" fill-opacity=".35" stroke="{RIM}" stroke-width="5"/><circle cx="14" cy="14" r="7" fill="none" stroke="{INK}" stroke-width="2.4"/><path d="M11 14H17M14 11V17" stroke="{INK}" stroke-width="2" stroke-linecap="round"/>')], ""),
    "zoom-out": ((14, 14), [svg([L(19.5, 19.5, 25, 25, 3.2)], f'<circle cx="14" cy="14" r="7" fill="{RIM}" fill-opacity=".35" stroke="{RIM}" stroke-width="5"/><circle cx="14" cy="14" r="7" fill="none" stroke="{INK}" stroke-width="2.4"/><path d="M11 14H17" stroke="{INK}" stroke-width="2" stroke-linecap="round"/>')], ""),
}
def bgra(job):
    s, size = job
    png = subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size)], input=s.encode(), capture_output=True, check=True).stdout
    raw = subprocess.run(["magick", "png:-", "-depth", "8", "rgba:-"], input=png, capture_output=True, check=True).stdout; b = bytearray(len(raw))
    for i in range(0, len(raw), 4): r, g, bl, a = raw[i:i + 4]; b[i:i + 4] = bytes((bl * a // 255, g * a // 255, r * a // 255, a))   # Xcursor хоче множене на прозорість
    return bytes(b)
SIZES = (20, 24, 32, 40, 48, 64)
with ThreadPoolExecutor(4) as pool:
    for name, ((hx, hy), frames, alias) in SET.items():
        jobs = [(f, z) for z in SIZES for f in frames]; toc, body, at = b"", b"", 16 + 12 * len(jobs)
        for (f, z), px in zip(jobs, pool.map(bgra, jobs)):
            toc += struct.pack("<III", 0xfffd0002, z, at + len(body))
            body += struct.pack("<IIIIIIIII", 36, 0xfffd0002, z, 1, z, z, round(hx * z / 32), round(hy * z / 32), 1500 // N if len(frames) > 1 else 0) + px
        open(f"{out}/{name}", "wb").write(b"Xcur" + struct.pack("<III", 16, 0x10000, len(jobs)) + toc + body)
        for a in alias.split():
            if os.path.lexists(f"{out}/{a}"): os.remove(f"{out}/{a}")
            os.symlink(name, f"{out}/{a}")
open(f"{here}/{NAME}/index.theme", "w").write("[Icon Theme]\nName="+NAME+"\nComment=Drawn for Driftline\nInherits=Adwaita,breeze_cursors\n")

for n, part in (("default", "a"), ("pointer", "h")):
    subprocess.run(["rsvg-convert", "-w", "112", "-h", "112", "-o", f"{home}/{key}-{part}.png"], input=SET[n][1][0].encode(), check=True)
subprocess.run(["tar", "--sort=name", "--owner=0", "--group=0", "--mtime=@0", "-cJf", f"{home}/{key}.tar.xz", "-C", here, NAME], check=True)
shutil.rmtree(here)
