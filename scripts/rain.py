#!/usr/bin/env python3
"""Цифровий дощ для віджета-термінала. Колір бере з палітри теми."""
import os, random, sys, time
sys.dont_write_bytecode = True
S = "ЖЩФЯЮЭБДЛШΣΩΨΔΛΞΠΘ0123456789<>*+="
sys.stdout.write("\x1b[?1049h\x1b[?25l"); drops = {}
while True:
    c, r = os.get_terminal_size(); out = []
    for x in range(0, c, 2):
        d = drops.get(x)
        if not d or d[0] - d[1] > r: d = drops[x] = [random.randint(-r, 0) if d is None else random.randint(-6, 0), random.randint(4, max(5, r)), random.random() < .5]
        y = d[0]
        if d[2] or random.random() < .8: d[0] += 1
        else: continue
        for at, look in ((y, "\x1b[1;97m"), (y - 1, "\x1b[0;96m"), (y - max(2, d[1] // 2), "\x1b[0;36m"), (y - d[1], None)):
            if 0 <= at < r: out.append("\x1b[%d;%dH" % (at + 1, x + 1) + (look + random.choice(S) if look else "\x1b[0m "))
    sys.stdout.write("".join(out)); sys.stdout.flush(); time.sleep(.07)
