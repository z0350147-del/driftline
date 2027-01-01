#!/usr/bin/env python3
"""Фото для нотаток: кладе копію в теку стану, щоб оригінал можна було прибрати чи перейменувати.
notepic.py ТЕКА файл…  |  notepic.py ТЕКА --paste (картинка з буфера). Друкує JSON: {"names": [...], "error": ""}"""
import json, os, shutil, subprocess, sys, urllib.parse, uuid

MOST = 40_000_000
MAGIC = ((b"\xff\xd8\xff", ".jpg"), (b"\x89PNG", ".png"), (b"GIF8", ".gif"), (b"BM", ".bmp"))

def kind(b):
    for m, ext in MAGIC:
        if b.startswith(m): return ext
    if b[:4] == b"RIFF" and b[8:12] == b"WEBP": return ".webp"
    if b[4:12] in (b"ftypavif", b"ftypavis"): return ".avif"

def main(d, what):
    os.makedirs(d, mode=0o700, exist_ok=True)
    names, error = [], ""
    def put(head, save):
        nonlocal error
        ext = kind(head)
        if not ext: error = "kind"; return
        n = uuid.uuid4().hex + ext; p = os.path.join(d, n)
        save(p); os.chmod(p, 0o600); names.append(n)
    if what == ["--paste"]:
        have = subprocess.run(["wl-paste", "-l"], capture_output=True, text=True, timeout=4).stdout.split()
        t = next((x for x in ("image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp") if x in have), None)
        if t:
            b = subprocess.run(["wl-paste", "-n", "-t", t], capture_output=True, timeout=15).stdout
            def write(p):
                with open(p, "wb") as f: f.write(b)
            if len(b) > MOST: error = "big"
            else: put(b[:16], write)
        elif "text/uri-list" in have: what = subprocess.run(["wl-paste", "-n", "-t", "text/uri-list"], capture_output=True, text=True, timeout=4).stdout.split("\n")
        else: error = "empty"
    for p in what if what != ["--paste"] else []:
        p = p.strip()
        if p.startswith("file://"): p = urllib.parse.unquote(urllib.parse.urlparse(p).path)
        if not p or not os.path.isfile(p): continue
        if os.path.getsize(p) > MOST: error = "big"; continue
        try:
            with open(p, "rb") as f: head = f.read(16)
            put(head, lambda to: shutil.copyfile(p, to))
        except OSError: error = "kind"
    print(json.dumps({"names": names, "error": error if not names else ""}))

if __name__ == "__main__":
    try: main(sys.argv[1], sys.argv[2:])
    except (OSError, subprocess.SubprocessError): print(json.dumps({"names": [], "error": "kind"}))
