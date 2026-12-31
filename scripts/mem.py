#!/usr/bin/env python3
"""Хто займає пам'ять. Рядок JSON: total, free, cache, swap, swapped (КБ) і apps: [[назва, КБ], ...] від найбільшого.
Рахуємо лише власну пам'ять процесів, без спільної: інакше браузер із купою вкладок рахувався б по кілька разів."""
import json, os, re

PAGE = os.sysconf("SC_PAGE_SIZE") // 1024
# самі по собі нічого не кажуть: називаємо те, що вони запустили
HOST = re.compile(r"^(python|node|electron|java|bash|sh|fish|zsh|perl|ruby|bun|deno|wine|gjs)[\d.]*(-preloader)?$")


def info():
    m = {}
    for l in open("/proc/meminfo"):
        k, v = l.split(":"); m[k] = int(v.split()[0])
    return m


def who(pid):
    try: name = os.path.basename(os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)"))
    except OSError: name = open(f"/proc/{pid}/comm").read().strip()
    if HOST.match(name):
        for a in open(f"/proc/{pid}/cmdline", errors="replace").read().split("\0")[1:]:
            if not a or a.startswith("-"): continue
            p = a.rstrip("/").split("/"); last = p[-1]
            if last in ("app.asar", "main.js", "index.js", "app", "__main__.py", "cli.js") and len(p) > 1: last = p[-2]
            return re.sub(r"\.(py|js|sh|mjs|jar)$", "", last)[:24] or name
    return "Driftline" if name in ("qs", "quickshell") else name


m, apps = info(), {}
for pid in filter(str.isdigit, os.listdir("/proc")):
    try:
        size = open(f"/proc/{pid}/statm").read().split(); own = (int(size[1]) - int(size[2])) * PAGE
        if own > 2048: n = who(pid); apps[n] = apps.get(n, 0) + own
    except (OSError, IndexError, ValueError): pass      # процес уже закінчився
print(json.dumps({"total": m["MemTotal"], "free": m["MemFree"], "cache": max(0, m["MemAvailable"] - m["MemFree"]), "swap": m.get("SwapTotal", 0),
                  "swapped": m.get("SwapTotal", 0) - m.get("SwapFree", 0), "apps": sorted(apps.items(), key=lambda a: -a[1])[:8]}, ensure_ascii=False))
